import '../../../core/utils/nutrition_calculator.dart';

enum WorkoutCategory {
  cardio('CARDIO', 'Kardio'),
  strength('STRENGTH', 'Kekuatan'),
  mobility('MOBILITY', 'Mobilitas');

  const WorkoutCategory(this.apiValue, this.labelId);

  final String apiValue;
  final String labelId;

  static WorkoutCategory fromApi(String raw) {
    return WorkoutCategory.values.firstWhere(
      (c) => c.apiValue == raw,
      orElse: () => WorkoutCategory.cardio,
    );
  }
}

class WorkoutCatalogItem {
  const WorkoutCatalogItem({
    required this.key,
    required this.title,
    required this.category,
    required this.recommendedLevel,
    required this.durationMinutes,
    required this.metValue,
    required this.description,
    required this.frequencyLabel,
  });

  final String key;
  final String title;
  final WorkoutCategory category;
  final ActivityLevel recommendedLevel;
  final int durationMinutes;
  final double metValue;
  final String description;
  final String frequencyLabel;

  int estimateBurned(double weightKg) {
    return NutritionCalculator.estimateWorkoutCalories(
      met: metValue,
      weightKg: weightKg,
      durationMinutes: durationMinutes,
    );
  }
}

class WorkoutCatalog {
  const WorkoutCatalog._();

  static const List<WorkoutCatalogItem> all = [
    WorkoutCatalogItem(
      key: 'jalan_santai',
      title: 'Jalan Santai',
      category: WorkoutCategory.cardio,
      recommendedLevel: ActivityLevel.sedentary,
      durationMinutes: 20,
      metValue: 3.3,
      description:
          'Langkah santai di dalam atau luar rumah untuk aktifkan metabolisme.',
      frequencyLabel: '4 sampai 5 kali/minggu',
    ),
    WorkoutCatalogItem(
      key: 'peregangan_kantor',
      title: 'Peregangan & Mobilitas Leher-Punggung',
      category: WorkoutCategory.mobility,
      recommendedLevel: ActivityLevel.sedentary,
      durationMinutes: 15,
      metValue: 2.3,
      description:
          'Mengurangi kaku otot akibat duduk lama tanpa membuat lelah.',
      frequencyLabel: 'Setiap hari',
    ),
    WorkoutCatalogItem(
      key: 'jalan_cepat',
      title: 'Jalan Cepat',
      category: WorkoutCategory.cardio,
      recommendedLevel: ActivityLevel.light,
      durationMinutes: 30,
      metValue: 4.3,
      description:
          'Ritme langkah cepat yang aman untuk sendi dan membakar lemak.',
      frequencyLabel: '3 sampai 4 kali/minggu',
    ),
    WorkoutCatalogItem(
      key: 'yoga_dasar',
      title: 'Yoga Aliran Ringan',
      category: WorkoutCategory.mobility,
      recommendedLevel: ActivityLevel.light,
      durationMinutes: 25,
      metValue: 3.0,
      description: 'Melatih keseimbangan, pernapasan, dan fleksibilitas inti.',
      frequencyLabel: '2 sampai 3 kali/minggu',
    ),
    WorkoutCatalogItem(
      key: 'latihan_beban_tubuh',
      title: 'Latihan Beban Tubuh Dasar',
      category: WorkoutCategory.strength,
      recommendedLevel: ActivityLevel.moderate,
      durationMinutes: 30,
      metValue: 5.0,
      description: 'Squat, push-up modifikasi, dan plank untuk jaga massa otot saat defisit.',
      frequencyLabel: '3 kali/minggu',
    ),
    WorkoutCatalogItem(
      key: 'jogging_ringan',
      title: 'Jogging Ritme Sedang',
      category: WorkoutCategory.cardio,
      recommendedLevel: ActivityLevel.moderate,
      durationMinutes: 30,
      metValue: 7.0,
      description: 'Lari santai stabil dengan napas terkontrol.',
      frequencyLabel: '2 sampai 3 kali/minggu',
    ),
    WorkoutCatalogItem(
      key: 'hiit_interval',
      title: 'Latihan Interval HIIT Terstruktur',
      category: WorkoutCategory.cardio,
      recommendedLevel: ActivityLevel.active,
      durationMinutes: 25,
      metValue: 8.5,
      description:
          'Kombinasi kerja cepat dan istirahat terukur untuk kebugaran tinggi.',
      frequencyLabel: '2 sampai 3 kali/minggu',
    ),
    WorkoutCatalogItem(
      key: 'latihan_kekuatan_penuh',
      title: 'Latihan Kekuatan Tubuh Penuh',
      category: WorkoutCategory.strength,
      recommendedLevel: ActivityLevel.active,
      durationMinutes: 40,
      metValue: 6.0,
      description: 'Compound movements terstruktur dengan jeda set 60 detik.',
      frequencyLabel: '3 sampai 4 kali/minggu',
    ),
  ];

  static List<WorkoutCatalogItem> prioritizedFor(ActivityLevel level) {
    final primary = all.where((w) => w.recommendedLevel == level).toList();
    final others = all.where((w) => w.recommendedLevel != level).toList();
    return [...primary, ...others];
  }
}

class WorkoutLogEntry {
  const WorkoutLogEntry({
    required this.id,
    required this.workoutKey,
    required this.workoutTitle,
    required this.category,
    required this.durationMinutes,
    required this.estimatedCaloriesBurned,
    required this.completedAt,
  });

  final String id;
  final String workoutKey;
  final String workoutTitle;
  final WorkoutCategory category;
  final int durationMinutes;
  final int estimatedCaloriesBurned;
  final DateTime completedAt;

  factory WorkoutLogEntry.fromJson(Map<String, dynamic> json) {
    return WorkoutLogEntry(
      id: json['id'] as String? ?? '',
      workoutKey: json['workoutKey'] as String? ?? '',
      workoutTitle: json['workoutTitle'] as String? ?? '',
      category: WorkoutCategory.fromApi(
        json['category'] as String? ?? 'CARDIO',
      ),
      durationMinutes: (json['durationMinutes'] as num?)?.toInt() ?? 0,
      estimatedCaloriesBurned:
          (json['estimatedCaloriesBurned'] as num?)?.toInt() ?? 0,
      completedAt:
          DateTime.tryParse(json['completedAt'] as String? ?? '')?.toLocal() ??
          DateTime.now(),
    );
  }
}
