import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/constants/nutrition_constants.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/nutrition_calculator.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/app_snackbar.dart';
import '../../../shared/widgets/bottom_nav_bar.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../../shared/widgets/icon_badge.dart';
import '../../../shared/widgets/loading_shimmer.dart';
import '../../../shared/widgets/medical_disclaimer_box.dart';
import '../../dashboard/presentation/dashboard_controller.dart';
import '../domain/workout_models.dart';
import 'workout_controller.dart';

class WorkoutScreen extends ConsumerStatefulWidget {
  const WorkoutScreen({super.key});

  @override
  ConsumerState<WorkoutScreen> createState() => _WorkoutScreenState();
}

class _WorkoutScreenState extends ConsumerState<WorkoutScreen> {
  WorkoutCategory? _selectedCategory;
  String? _completingKey;

  Future<void> _completeWorkout(
    WorkoutCatalogItem item,
    double weightKg,
  ) async {
    if (_completingKey != null) return;
    setState(() => _completingKey = item.key);
    try {
      await ref
          .read(workoutControllerProvider.notifier)
          .completeWorkout(item: item, weightKg: weightKg);
      if (!mounted) return;
      AppSnackbar.show(context, '${item.title} dicatat selesai.');
    } catch (e) {
      if (!mounted) return;
      AppSnackbar.show(context, e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _completingKey = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final workoutAsync = ref.watch(workoutControllerProvider);
    final profile = ref.watch(dashboardControllerProvider).valueOrNull?.profile;
    final activityLevel = profile?.activityLevel ?? ActivityLevel.moderate;
    final weightKg = profile?.currentWeightKg ?? 68.0;

    final catalog = WorkoutCatalog.prioritizedFor(activityLevel).where((item) {
      if (_selectedCategory == null) return true;
      return item.category == _selectedCategory;
    }).toList();

    return Scaffold(
      backgroundColor: AppColors.bg,
      bottomNavigationBar: const AppBottomNavBar(currentPath: '/workouts'),
      body: SafeArea(
        child: workoutAsync.when(
          loading: () => ListView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            children: const [
              LoadingShimmerBox(height: 44),
              SizedBox(height: AppSpacing.lg),
              LoadingShimmerBox(height: 110, radius: AppRadius.lg),
              SizedBox(height: AppSpacing.md),
              LoadingShimmerBox(height: 130, radius: AppRadius.lg),
            ],
          ),
          error: (error, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.xxl),
              child: EmptyStateCard(
                icon: Icons.fitness_center_rounded,
                badgeColor: AppColors.dangerBg,
                iconColor: AppColors.danger,
                title: 'Gagal memuat latihan',
                subtitle: error.toString(),
                actionLabel: 'Coba Lagi',
                onAction: () => ref.invalidate(workoutControllerProvider),
              ),
            ),
          ),
          data: (logs) {
            final now = DateTime.now();
            final monday = DateTime(
              now.year,
              now.month,
              now.day,
            ).subtract(Duration(days: now.weekday - 1));
            final weekLogs = logs
                .where((l) => !l.completedAt.isBefore(monday))
                .toList();
            final weekTarget = activityLevel.weeklySessionTarget;
            final weekRatio = weekTarget > 0
                ? (weekLogs.length / weekTarget).clamp(0.0, 1.0)
                : 0.0;

            return RefreshIndicator(
              onRefresh: () async {
                ref.invalidate(workoutControllerProvider);
                await ref.read(workoutControllerProvider.future);
              },
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.lg,
                  AppSpacing.lg,
                  AppSpacing.xxxxl,
                ),
                children: [
                  Text('Rekomendasi Olahraga', style: AppTextStyles.titleLg()),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Disesuaikan dengan level aktivitasmu: ${activityLevel.labelId}.',
                    style: AppTextStyles.bodySm(),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  AppCard(
                    color: AppColors.primaryTint,
                    borderColor: AppColors.primarySoft,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Progres Minggu Ini',
                                style: AppTextStyles.label(
                                  color: AppColors.primaryDeep,
                                ),
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Text(
                              '${weekLogs.length} / $weekTarget sesi',
                              style: AppTextStyles.titleSm(),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(AppRadius.full),
                          child: LinearProgressIndicator(
                            value: weekRatio,
                            minHeight: 8,
                            backgroundColor: AppColors.surface,
                            color: AppColors.primaryDeep,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          NutritionConstants.workoutAntiDoubleCountNote,
                          style: AppTextStyles.bodySm(
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(right: AppSpacing.xs),
                          child: ChoiceChip(
                            label: const Text('Semua'),
                            selected: _selectedCategory == null,
                            onSelected: (_) =>
                                setState(() => _selectedCategory = null),
                            selectedColor: AppColors.primary,
                            labelStyle: AppTextStyles.label(
                              color: _selectedCategory == null
                                  ? AppColors.onPrimary
                                  : AppColors.textPrimary,
                            ),
                          ),
                        ),
                        ...WorkoutCategory.values.map((cat) {
                          final selected = _selectedCategory == cat;
                          return Padding(
                            padding: const EdgeInsets.only(
                              right: AppSpacing.xs,
                            ),
                            child: ChoiceChip(
                              label: Text(cat.labelId),
                              selected: selected,
                              onSelected: (_) =>
                                  setState(() => _selectedCategory = cat),
                              selectedColor: AppColors.primary,
                              labelStyle: AppTextStyles.label(
                                color: selected
                                    ? AppColors.onPrimary
                                    : AppColors.textPrimary,
                              ),
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  ...catalog.map((item) {
                    final isPriority = item.recommendedLevel == activityLevel;
                    final estBurn = item.estimateBurned(weightKg);
                    final isSaving = _completingKey == item.key;

                    return Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.md),
                      child: AppCard(
                        borderColor: isPriority
                            ? AppColors.primary
                            : AppColors.outline,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Flexible(
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: AppSpacing.sm,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: isPriority
                                          ? AppColors.primaryTint
                                          : AppColors.surfaceMuted,
                                      borderRadius: BorderRadius.circular(
                                        AppRadius.full,
                                      ),
                                    ),
                                    child: Text(
                                      isPriority
                                          ? 'Cocok Untukmu'
                                          : item.category.labelId,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppTextStyles.label(
                                        color: isPriority
                                            ? AppColors.primaryDeep
                                            : AppColors.textSecondary,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                Expanded(
                                  child: Text(
                                    '${item.durationMinutes} mnt  |  ~${AppFormatters.kcal(estBurn)}',
                                    textAlign: TextAlign.end,
                                    style: AppTextStyles.label(),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            Text(item.title, style: AppTextStyles.titleSm()),
                            const SizedBox(height: 2),
                            Text(
                              item.description,
                              style: AppTextStyles.bodySm(),
                            ),
                            const SizedBox(height: AppSpacing.md),
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    item.frequencyLabel,
                                    style: AppTextStyles.bodySm(),
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                FilledButton(
                                  onPressed: isSaving
                                      ? null
                                      : () => _completeWorkout(item, weightKg),
                                  style: FilledButton.styleFrom(
                                    backgroundColor: AppColors.primary,
                                    foregroundColor: AppColors.onPrimary,
                                  ),
                                  child: isSaving
                                      ? const SizedBox(
                                          width: 16,
                                          height: 16,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: AppColors.onPrimary,
                                          ),
                                        )
                                      : const Text('Selesai'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                  const SizedBox(height: AppSpacing.sm),
                  const MedicalDisclaimerBox(
                    text: NutritionConstants.workoutSafetyNote,
                  ),
                  if (logs.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.xl),
                    Text('Riwayat Latihan', style: AppTextStyles.titleMd()),
                    const SizedBox(height: AppSpacing.sm),
                    ...logs.map((entry) {
                      final dateLabel = DateFormat(
                        'd MMM, HH:mm',
                        'id_ID',
                      ).format(entry.completedAt);
                      return Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                        child: AppCard(
                          padding: const EdgeInsets.all(AppSpacing.md),
                          child: Row(
                            children: [
                              const IconBadge(
                                icon: Icons.check_circle_outline_rounded,
                                backgroundColor: AppColors.primaryTint,
                                foregroundColor: AppColors.primaryDeep,
                              ),
                              const SizedBox(width: AppSpacing.md),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      entry.workoutTitle,
                                      style: AppTextStyles.titleSm(),
                                    ),
                                    Text(
                                      '$dateLabel | ${entry.durationMinutes} mnt | ~${AppFormatters.kcal(entry.estimatedCaloriesBurned)}',
                                      style: AppTextStyles.bodySm(),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                tooltip: 'Hapus riwayat latihan',
                                icon: const Icon(
                                  Icons.delete_outline_rounded,
                                  color: AppColors.textSecondary,
                                ),
                                onPressed: () async {
                                  await ref
                                      .read(workoutControllerProvider.notifier)
                                      .deleteWorkout(entry.id);
                                  if (context.mounted) {
                                    AppSnackbar.show(
                                      context,
                                      'Riwayat latihan dihapus.',
                                    );
                                  }
                                },
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                  ],
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
