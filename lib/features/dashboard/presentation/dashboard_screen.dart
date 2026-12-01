import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/app_snackbar.dart';
import '../../../shared/widgets/bottom_nav_bar.dart';
import '../../../shared/widgets/circle_icon_button.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../../shared/widgets/icon_badge.dart';
import '../../../shared/widgets/loading_shimmer.dart';
import '../../../shared/widgets/quota_banner.dart';
import '../../food_logging/presentation/food_logging_controller.dart';
import '../../notifications/presentation/notification_inbox_controller.dart';
import '../domain/dashboard_summary.dart';
import 'dashboard_controller.dart';
import 'widgets/advice_card.dart';
import 'widgets/calorie_ring.dart';
import 'widgets/macro_bar.dart';
import 'widgets/meal_card.dart';
import 'widgets/week_strip.dart';
import 'widgets/workout_quick_card.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedDate = ref.watch(selectedDashboardDateProvider);
    final dashboardAsync = ref.watch(dashboardControllerProvider);

    return Scaffold(
      backgroundColor: AppColors.bg,
      bottomNavigationBar: const AppBottomNavBar(currentPath: '/home'),
      body: SafeArea(
        child: dashboardAsync.when(
          loading: () => const _DashboardLoading(),
          error: (error, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.xxl),
              child: EmptyStateCard(
                icon: Icons.cloud_off_rounded,
                badgeColor: AppColors.dangerBg,
                iconColor: AppColors.danger,
                title: 'Gagal memuat ringkasan',
                subtitle: error.toString(),
                actionLabel: 'Coba Lagi',
                onAction: () =>
                    ref.read(dashboardControllerProvider.notifier).refresh(),
              ),
            ),
          ),
          data: (summary) =>
              _DashboardBody(summary: summary, selectedDate: selectedDate),
        ),
      ),
    );
  }
}

class _DashboardBody extends ConsumerWidget {
  const _DashboardBody({required this.summary, required this.selectedDate});

  final DashboardSummary summary;
  final DateTime selectedDate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final firstName =
        (summary.profile.fullName ?? '').trim().split(' ').firstOrNull ??
        'Sobat Diet';
    final displayFirstName = firstName.isEmpty ? 'Sobat Diet' : firstName;

    final latestAdvice = summary.foodLogs
        .where((f) => f.aiAdvice != null && f.aiAdvice!.trim().isNotEmpty)
        .map((f) => f.aiAdvice!)
        .firstOrNull;

    final waterTarget = summary.target.targetWaterMl <= 0
        ? 2000
        : summary.target.targetWaterMl;
    final waterRatio = (summary.waterMl / waterTarget).clamp(0.0, 1.0);
    final unreadCount = ref.watch(
      notificationInboxControllerProvider.select((s) => s.unreadCount),
    );

    return RefreshIndicator(
      onRefresh: () => ref.read(dashboardControllerProvider.notifier).refresh(),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.md,
          AppSpacing.lg,
          AppSpacing.xxxxl,
        ),
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppFormatters.greeting(),
                      style: AppTextStyles.bodySm(),
                    ),
                    Text(displayFirstName, style: AppTextStyles.titleLg()),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.xs,
                ),
                decoration: BoxDecoration(
                  color: AppColors.primaryTint,
                  borderRadius: BorderRadius.circular(AppRadius.full),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.local_fire_department_rounded,
                      color: AppColors.primaryDeep,
                      size: 16,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '${summary.streakDays} hari',
                      style: AppTextStyles.label(color: AppColors.primaryDeep),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Stack(
                clipBehavior: Clip.none,
                children: [
                  CircleIconButton(
                    icon: Icons.notifications_none_rounded,
                    semanticLabel: 'Notifikasi',
                    onPressed: () => context.push('/notifications'),
                  ),
                  if (unreadCount > 0)
                    Positioned(
                      right: 2,
                      top: 2,
                      child: Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: AppColors.primaryDeep,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: AppColors.surface,
                            width: 1.5,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(width: AppSpacing.xs),
              CircleIconButton(
                icon: Icons.settings_outlined,
                semanticLabel: 'Pengaturan akun',
                onPressed: () => context.push('/settings'),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          WeekStrip(
            selectedDate: selectedDate,
            loggedDates: summary.loggedDatesWeek,
            onSelectDate: (date) =>
                ref.read(dashboardControllerProvider.notifier).selectDate(date),
          ),
          if (summary.quotaWarning) ...[
            const SizedBox(height: AppSpacing.md),
            QuotaBanner(
              message: summary.remainingCalories < 0
                  ? 'Asupan hari ini melewati kuota ${AppFormatters.kcal(summary.remainingCalories.abs())}. Pilih menu ringan pada makan berikutnya.'
                  : 'Kuota kalorimu hampir habis, tersisa ${AppFormatters.kcal(summary.remainingCalories)} lagi.',
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          AppCard(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              children: [
                CalorieRing(
                  consumedCalories: summary.consumedCalories,
                  targetCalories: summary.target.targetCalories,
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    Expanded(
                      child: _CalorieMeta(
                        label: 'Masuk',
                        value: AppFormatters.kcal(summary.consumedCalories),
                      ),
                    ),
                    Container(width: 1, height: 28, color: AppColors.outline),
                    Expanded(
                      child: _CalorieMeta(
                        label: 'Target',
                        value: AppFormatters.kcal(
                          summary.target.targetCalories,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xl),
                Row(
                  children: [
                    Expanded(
                      child: MacroBar(
                        label: 'Karbo',
                        consumedG: summary.consumedCarbsG,
                        targetG: summary.target.targetCarbsG,
                        color: AppColors.carbs,
                        tint: AppColors.carbsTint,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: MacroBar(
                        label: 'Protein',
                        consumedG: summary.consumedProteinG,
                        targetG: summary.target.targetProteinG,
                        color: AppColors.protein,
                        tint: AppColors.proteinTint,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: MacroBar(
                        label: 'Lemak',
                        consumedG: summary.consumedFatG,
                        targetG: summary.target.targetFatG,
                        color: AppColors.fat,
                        tint: AppColors.fatTint,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          AppCard(
            onTap: () => context.go('/water'),
            child: Row(
              children: [
                const IconBadge(
                  icon: Icons.water_drop_rounded,
                  backgroundColor: AppColors.waterTint,
                  foregroundColor: AppColors.water,
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Hidrasi Harian', style: AppTextStyles.label()),
                      const SizedBox(height: 2),
                      Text(
                        '${AppFormatters.ml(summary.waterMl)} / ${AppFormatters.ml(waterTarget)}',
                        style: AppTextStyles.titleSm(),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(AppRadius.full),
                        child: LinearProgressIndicator(
                          value: waterRatio,
                          minHeight: 6,
                          backgroundColor: AppColors.waterTint,
                          color: AppColors.water,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.textSecondary,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          WorkoutQuickCard(
            activityLevel: summary.profile.activityLevel,
            completedThisWeek: summary.workoutLogsWeek.length,
            onTap: () => context.go('/workouts'),
          ),
          if (latestAdvice != null) ...[
            const SizedBox(height: AppSpacing.md),
            AdviceCard(advice: latestAdvice),
          ],
          const SizedBox(height: AppSpacing.xl),
          Row(
            children: [
              Expanded(
                child: Text('Catatan Makan', style: AppTextStyles.titleMd()),
              ),
              TextButton(
                onPressed: () => context.push('/log-food'),
                child: const Text('Tambah'),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          if (summary.foodLogs.isEmpty)
            EmptyStateCard(
              icon: Icons.restaurant_menu_rounded,
              title: 'Belum ada makanan hari ini',
              subtitle: 'Ketik makananmu dengan bahasa sehari-hari dan biarkan AI menghitung kalorinya.',
              actionLabel: 'Catat Makan Sekarang',
              onAction: () => context.push('/log-food'),
            )
          else
            ...summary.foodLogs.map(
              (entry) => Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: MealCard(
                  entry: entry,
                  onDelete: () async {
                    final confirm = await showDialog<bool>(
                      context: context,
                      builder: (dialogCtx) => AlertDialog(
                        title: const Text('Hapus catatan makan?'),
                        content: Text(
                          'Catatan "${entry.rawInputText}" akan dihapus dari ringkasan hari ini.',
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
                            child: const Text('Hapus'),
                          ),
                        ],
                      ),
                    );
                    if (confirm != true || !context.mounted) return;
                    ref
                        .read(dashboardControllerProvider.notifier)
                        .removeFoodOptimistically(entry.id);
                    try {
                      await ref
                          .read(foodLoggingControllerProvider.notifier)
                          .deleteFoodLog(entry.id);
                      if (context.mounted) {
                        AppSnackbar.show(context, 'Catatan makan dihapus.');
                      }
                    } catch (e) {
                      ref.invalidate(dashboardControllerProvider);
                      if (context.mounted) {
                        AppSnackbar.show(context, e.toString(), isError: true);
                      }
                    }
                  },
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _CalorieMeta extends StatelessWidget {
  const _CalorieMeta({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(label, style: AppTextStyles.bodySm()),
        const SizedBox(height: 2),
        Text(value, style: AppTextStyles.titleSm()),
      ],
    );
  }
}

class _DashboardLoading extends StatelessWidget {
  const _DashboardLoading();

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: const [
        LoadingShimmerBox(height: 56),
        SizedBox(height: AppSpacing.lg),
        LoadingShimmerBox(height: 64),
        SizedBox(height: AppSpacing.lg),
        LoadingShimmerBox(height: 290, radius: AppRadius.lg),
        SizedBox(height: AppSpacing.md),
        LoadingShimmerBox(height: 82, radius: AppRadius.lg),
        SizedBox(height: AppSpacing.md),
        LoadingShimmerBox(height: 82, radius: AppRadius.lg),
      ],
    );
  }
}
