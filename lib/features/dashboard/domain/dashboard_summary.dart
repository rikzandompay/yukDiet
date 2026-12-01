import '../../food_logging/domain/food_models.dart';
import '../../onboarding/domain/daily_target.dart';
import '../../onboarding/domain/user_profile.dart';
import '../../workouts/domain/workout_models.dart';

class DashboardSummary {
  const DashboardSummary({
    required this.profile,
    required this.target,
    required this.date,
    required this.consumedCalories,
    required this.consumedCarbsG,
    required this.consumedProteinG,
    required this.consumedFatG,
    required this.waterMl,
    required this.streakDays,
    required this.quotaWarning,
    required this.loggedDatesWeek,
    required this.foodLogs,
    required this.workoutLogsWeek,
    required this.remainingAiQuota,
  });

  final UserProfile profile;
  final DailyTarget target;
  final String date;
  final int consumedCalories;
  final double consumedCarbsG;
  final double consumedProteinG;
  final double consumedFatG;
  final int waterMl;
  final int streakDays;
  final bool quotaWarning;
  final List<String> loggedDatesWeek;
  final List<FoodLogEntry> foodLogs;
  final List<WorkoutLogEntry> workoutLogsWeek;
  final int remainingAiQuota;

  int get remainingCalories => target.targetCalories - consumedCalories;

  DashboardSummary copyWith({
    List<FoodLogEntry>? foodLogs,
    int? consumedCalories,
    double? consumedCarbsG,
    double? consumedProteinG,
    double? consumedFatG,
  }) {
    return DashboardSummary(
      profile: profile,
      target: target,
      date: date,
      consumedCalories: consumedCalories ?? this.consumedCalories,
      consumedCarbsG: consumedCarbsG ?? this.consumedCarbsG,
      consumedProteinG: consumedProteinG ?? this.consumedProteinG,
      consumedFatG: consumedFatG ?? this.consumedFatG,
      waterMl: waterMl,
      streakDays: streakDays,
      quotaWarning: quotaWarning,
      loggedDatesWeek: loggedDatesWeek,
      foodLogs: foodLogs ?? this.foodLogs,
      workoutLogsWeek: workoutLogsWeek,
      remainingAiQuota: remainingAiQuota,
    );
  }

  factory DashboardSummary.fromJson(Map<String, dynamic> json) {
    return DashboardSummary(
      profile: UserProfile.fromJson(
        json['profile'] as Map<String, dynamic>? ?? {},
      ),
      target: DailyTarget.fromJson(
        json['target'] as Map<String, dynamic>? ?? {},
      ),
      date: json['date'] as String? ?? '',
      consumedCalories: (json['consumedCalories'] as num?)?.toInt() ?? 0,
      consumedCarbsG: (json['consumedCarbsG'] as num?)?.toDouble() ?? 0,
      consumedProteinG: (json['consumedProteinG'] as num?)?.toDouble() ?? 0,
      consumedFatG: (json['consumedFatG'] as num?)?.toDouble() ?? 0,
      waterMl: (json['waterMl'] as num?)?.toInt() ?? 0,
      streakDays: (json['streakDays'] as num?)?.toInt() ?? 0,
      quotaWarning: json['quotaWarning'] as bool? ?? false,
      loggedDatesWeek: (json['loggedDatesWeek'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
      foodLogs: (json['foodLogs'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(FoodLogEntry.fromJson)
          .toList(),
      workoutLogsWeek: (json['workoutLogsWeek'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(WorkoutLogEntry.fromJson)
          .toList(),
      remainingAiQuota: (json['remainingAiQuota'] as num?)?.toInt() ?? 20,
    );
  }
}
