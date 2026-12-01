import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/utils/nutrition_calculator.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/icon_badge.dart';
import '../../../workouts/domain/workout_models.dart';

class WorkoutQuickCard extends StatelessWidget {
  const WorkoutQuickCard({
    super.key,
    required this.activityLevel,
    required this.completedThisWeek,
    required this.onTap,
  });

  final ActivityLevel activityLevel;
  final int completedThisWeek;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final recommended = WorkoutCatalog.prioritizedFor(activityLevel).first;
    final targetSessions = activityLevel.weeklySessionTarget;

    return AppCard(
      onTap: onTap,
      child: Row(
        children: [
          const IconBadge(
            icon: Icons.fitness_center_rounded,
            backgroundColor: AppColors.carbsTint,
            foregroundColor: AppColors.carbs,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Rekomendasi Olahraga (${activityLevel.labelId})',
                  style: AppTextStyles.label(),
                ),
                const SizedBox(height: 2),
                Text(
                  '${recommended.title} (${recommended.durationMinutes} mnt)',
                  style: AppTextStyles.titleSm(),
                ),
                const SizedBox(height: 2),
                Text(
                  'Minggu ini: $completedThisWeek dari $targetSessions sesi',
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
    );
  }
}
