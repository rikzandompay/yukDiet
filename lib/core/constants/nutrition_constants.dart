class NutritionConstants {
  const NutritionConstants._();

  static const double dailyDeficitKcal = 500;
  static const double minCaloriesFemale = 1200;
  static const double minCaloriesMale = 1500;

  static const double carbsRatio = 0.40;
  static const double proteinRatio = 0.30;
  static const double fatRatio = 0.30;
  static const double waterMlPerKg = 35;

  static const double sedentaryFactor = 1.2;
  static const double lightFactor = 1.375;
  static const double moderateFactor = 1.55;
  static const double activeFactor = 1.725;

  static const double quotaWarningThreshold = 0.20;
  static const double recalibrationDeltaKg = 2.0;
  static const int recalibrationSnoozeDays = 7;
  static const int aiDailyRateLimit = 20;

  static const String medicalDisclaimer =
      'Estimasi kalori dan saran penyesuaian dihasilkan oleh AI untuk tujuan edukasi dan pelacakan harian, bukan pengganti nasihat medis atau ahli gizi klinis.';

  static const String workoutSafetyNote =
      'Rekomendasi umum sesuai tingkat aktivitas, sesuaikan intensitas dengan kondisi tubuhmu.';

  static const String workoutAntiDoubleCountNote =
      'Kalori olahraga tidak otomatis menambah kuota makan karena sudah diperhitungkan dalam TDEE aktivitas harianmu.';
}
