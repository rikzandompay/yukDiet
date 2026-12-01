import 'user_profile.dart';

class DailyTarget {
  const DailyTarget({
    required this.id,
    required this.bmr,
    required this.tdee,
    required this.targetCalories,
    required this.targetCarbsG,
    required this.targetProteinG,
    required this.targetFatG,
    required this.targetWaterMl,
  });

  final String id;
  final int bmr;
  final int tdee;
  final int targetCalories;
  final int targetCarbsG;
  final int targetProteinG;
  final int targetFatG;
  final int targetWaterMl;

  factory DailyTarget.fromJson(Map<String, dynamic> json) {
    return DailyTarget(
      id: json['id'] as String? ?? '',
      bmr: (json['bmr'] as num?)?.toInt() ?? 0,
      tdee: (json['tdee'] as num?)?.toInt() ?? 0,
      targetCalories: (json['targetCalories'] as num?)?.toInt() ?? 0,
      targetCarbsG: (json['targetCarbsG'] as num?)?.toInt() ?? 0,
      targetProteinG: (json['targetProteinG'] as num?)?.toInt() ?? 0,
      targetFatG: (json['targetFatG'] as num?)?.toInt() ?? 0,
      targetWaterMl: (json['targetWaterMl'] as num?)?.toInt() ?? 2000,
    );
  }
}

class OnboardingResult {
  const OnboardingResult({
    required this.profile,
    required this.target,
    required this.hitSafeMinimum,
  });

  final UserProfile profile;
  final DailyTarget target;
  final bool hitSafeMinimum;

  factory OnboardingResult.fromJson(Map<String, dynamic> json) {
    return OnboardingResult(
      profile: UserProfile.fromJson(
        json['profile'] as Map<String, dynamic>? ?? {},
      ),
      target: DailyTarget.fromJson(
        json['target'] as Map<String, dynamic>? ?? {},
      ),
      hitSafeMinimum: json['hitSafeMinimum'] as bool? ?? false,
    );
  }
}
