import '../constants/nutrition_constants.dart';

enum Gender {
  male('MALE', 'Pria'),
  female('FEMALE', 'Wanita');

  const Gender(this.apiValue, this.labelId);
  final String apiValue;
  final String labelId;

  static Gender fromApi(String raw) {
    return Gender.values.firstWhere(
      (g) => g.apiValue == raw,
      orElse: () => Gender.male,
    );
  }
}

enum ActivityLevel {
  sedentary(
    'SEDENTARY',
    'Sedikit gerak',
    'Kerja duduk, jarang olahraga (1,2x)',
    NutritionConstants.sedentaryFactor,
    2,
  ),
  light(
    'LIGHT',
    'Ringan',
    'Olahraga ringan 1 sampai 3 kali/minggu (1,375x)',
    NutritionConstants.lightFactor,
    3,
  ),
  moderate(
    'MODERATE',
    'Sedang',
    'Olahraga rutin 3 sampai 5 kali/minggu (1,55x)',
    NutritionConstants.moderateFactor,
    4,
  ),
  active(
    'ACTIVE',
    'Aktif',
    'Aktivitas fisik atau olahraga 6 sampai 7 kali/minggu (1,725x)',
    NutritionConstants.activeFactor,
    5,
  );

  const ActivityLevel(
    this.apiValue,
    this.labelId,
    this.descriptionId,
    this.factor,
    this.weeklySessionTarget,
  );

  final String apiValue;
  final String labelId;
  final String descriptionId;
  final double factor;
  final int weeklySessionTarget;

  static ActivityLevel fromApi(String raw) {
    return ActivityLevel.values.firstWhere(
      (a) => a.apiValue == raw,
      orElse: () => ActivityLevel.moderate,
    );
  }
}

class NutritionPlan {
  const NutritionPlan({
    required this.bmr,
    required this.tdee,
    required this.targetCalories,
    required this.targetCarbsG,
    required this.targetProteinG,
    required this.targetFatG,
    required this.targetWaterMl,
    required this.hitSafeMinimum,
  });

  final int bmr;
  final int tdee;
  final int targetCalories;
  final int targetCarbsG;
  final int targetProteinG;
  final int targetFatG;
  final int targetWaterMl;
  final bool hitSafeMinimum;
}

class NutritionCalculator {
  const NutritionCalculator._();

  static int roundHalfUp(double value) => (value + 1e-9).round();

  static int calculateAge(DateTime birthDate, DateTime today) {
    var age = today.year - birthDate.year;
    if (today.month < birthDate.month ||
        (today.month == birthDate.month && today.day < birthDate.day)) {
      age -= 1;
    }
    return age < 0 ? 0 : age;
  }

  /// Menghitung BMR, TDEE, Target Defisit Aman, Makro, dan Target Air (Mifflin-St Jeor).
  static NutritionPlan calculate({
    required Gender gender,
    required DateTime birthDate,
    required double heightCm,
    required double weightKg,
    required ActivityLevel activityLevel,
    DateTime? today,
  }) {
    final refDate = today ?? DateTime.now();
    final age = calculateAge(birthDate, refDate);
    final genderOffset = gender == Gender.male ? 5.0 : -161.0;

    final bmrRaw =
        (10.0 * weightKg) + (6.25 * heightCm) - (5.0 * age) + genderOffset;
    final tdeeRaw = bmrRaw * activityLevel.factor;
    final minKcal = gender == Gender.male
        ? NutritionConstants.minCaloriesMale
        : NutritionConstants.minCaloriesFemale;

    final deficitRaw = tdeeRaw - NutritionConstants.dailyDeficitKcal;
    final hitSafeMinimum = deficitRaw < minKcal;
    final targetCalories = roundHalfUp(
      deficitRaw < minKcal ? minKcal : deficitRaw,
    );

    final targetCarbsG = roundHalfUp(
      (NutritionConstants.carbsRatio * targetCalories) / 4.0,
    );
    final targetProteinG = roundHalfUp(
      (NutritionConstants.proteinRatio * targetCalories) / 4.0,
    );
    final targetFatG = roundHalfUp(
      (NutritionConstants.fatRatio * targetCalories) / 9.0,
    );
    final targetWaterMl = roundHalfUp(
      weightKg * NutritionConstants.waterMlPerKg,
    );

    return NutritionPlan(
      bmr: roundHalfUp(bmrRaw),
      tdee: roundHalfUp(tdeeRaw),
      targetCalories: targetCalories,
      targetCarbsG: targetCarbsG,
      targetProteinG: targetProteinG,
      targetFatG: targetFatG,
      targetWaterMl: targetWaterMl,
      hitSafeMinimum: hitSafeMinimum,
    );
  }

  static bool shouldWarnQuota({
    required int targetCalories,
    required int consumedCalories,
    required int targetCarbsG,
    required double consumedCarbsG,
  }) {
    if (targetCalories <= 0 || targetCarbsG <= 0) return false;
    final remCalRatio = (targetCalories - consumedCalories) / targetCalories;
    final remCarbRatio = (targetCarbsG - consumedCarbsG) / targetCarbsG;
    return remCalRatio < NutritionConstants.quotaWarningThreshold ||
        remCarbRatio < NutritionConstants.quotaWarningThreshold;
  }

  static bool needsRecalibration({
    required double currentWeightKg,
    required double lastCalibratedKg,
  }) {
    return (currentWeightKg - lastCalibratedKg).abs() >=
        NutritionConstants.recalibrationDeltaKg - 1e-9;
  }

  static bool isRecalibrationSnoozed({
    required double currentDeltaKg,
    double? snoozedDeltaKg,
    DateTime? snoozedAt,
    DateTime? now,
  }) {
    if (snoozedAt == null || snoozedDeltaKg == null) return false;
    final current = now ?? DateTime.now();
    final elapsedDays = current.difference(snoozedAt).inDays;
    if (elapsedDays >= NutritionConstants.recalibrationSnoozeDays) {
      return false;
    }
    return currentDeltaKg.abs() <= snoozedDeltaKg.abs() + 0.05;
  }

  static int estimateWorkoutCalories({
    required double met,
    required double weightKg,
    required int durationMinutes,
  }) {
    if (met <= 0 || weightKg <= 0 || durationMinutes <= 0) return 0;
    return roundHalfUp(met * weightKg * (durationMinutes / 60.0));
  }
}
