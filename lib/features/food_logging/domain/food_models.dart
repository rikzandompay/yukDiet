import '../../../core/utils/nutrition_calculator.dart';

enum MealType {
  breakfast('BREAKFAST', 'Sarapan'),
  lunch('LUNCH', 'Makan Siang'),
  dinner('DINNER', 'Makan Malam'),
  snack('SNACK', 'Camilan');

  const MealType(this.apiValue, this.labelId);

  final String apiValue;
  final String labelId;

  static MealType fromApi(String raw) {
    return MealType.values.firstWhere(
      (m) => m.apiValue == raw,
      orElse: () => MealType.lunch,
    );
  }
}

enum CookingMethod {
  kukus('Kukus', 0.95),
  rebus('Rebus', 0.90),
  bakar('Bakar', 1.00),
  tumis('Tumis', 1.08),
  goreng('Goreng', 1.20);

  const CookingMethod(this.labelId, this.multiplier);

  final String labelId;
  final double multiplier;

  static CookingMethod fromLabel(String raw) {
    final normalized = raw.trim().toLowerCase();
    for (final method in CookingMethod.values) {
      if (normalized.contains(method.labelId.toLowerCase())) {
        return method;
      }
    }
    return CookingMethod.bakar;
  }
}

class FoodItemDraft {
  const FoodItemDraft({
    required this.name,
    required this.portionDesc,
    required this.baseCalories,
    required this.baseCarbsG,
    required this.baseProteinG,
    required this.baseFatG,
    required this.initialMethod,
    required this.selectedMethod,
    this.portionMultiplier = 1.0,
  });

  final String name;
  final String portionDesc;
  final int baseCalories;
  final double baseCarbsG;
  final double baseProteinG;
  final double baseFatG;
  final CookingMethod initialMethod;
  final CookingMethod selectedMethod;
  final double portionMultiplier;

  double get effectiveFactor =>
      portionMultiplier *
      (selectedMethod.multiplier / initialMethod.multiplier);

  int get scaledCalories =>
      NutritionCalculator.roundHalfUp(baseCalories * effectiveFactor);

  double get scaledCarbsG =>
      double.parse((baseCarbsG * effectiveFactor).toStringAsFixed(1));

  double get scaledProteinG =>
      double.parse((baseProteinG * effectiveFactor).toStringAsFixed(1));

  double get scaledFatG =>
      double.parse((baseFatG * effectiveFactor).toStringAsFixed(1));

  factory FoodItemDraft.fromJson(Map<String, dynamic> json) {
    final method = CookingMethod.fromLabel(
      json['cookingMethod'] as String? ?? 'Bakar',
    );
    return FoodItemDraft(
      name: json['name'] as String? ?? 'Makanan',
      portionDesc: json['portionDesc'] as String? ?? '1 porsi',
      baseCalories: (json['calories'] as num?)?.round() ?? 0,
      baseCarbsG: (json['carbsG'] as num?)?.toDouble() ?? 0,
      baseProteinG: (json['proteinG'] as num?)?.toDouble() ?? 0,
      baseFatG: (json['fatG'] as num?)?.toDouble() ?? 0,
      initialMethod: method,
      selectedMethod: method,
      portionMultiplier: 1.0,
    );
  }

  Map<String, dynamic> toSavedJson() => {
    'name': name,
    'portionDesc': portionMultiplier == 1.0
        ? portionDesc
        : '$portionDesc (${portionMultiplier.toStringAsFixed(2).replaceAll(RegExp(r'\.?0+$'), '')}x)',
    'cookingMethod': selectedMethod.labelId,
    'calories': scaledCalories,
    'carbsG': scaledCarbsG,
    'proteinG': scaledProteinG,
    'fatG': scaledFatG,
  };

  FoodItemDraft copyWith({
    CookingMethod? selectedMethod,
    double? portionMultiplier,
  }) {
    final nextPortion = portionMultiplier != null
        ? portionMultiplier.clamp(0.25, 5.0)
        : this.portionMultiplier;
    return FoodItemDraft(
      name: name,
      portionDesc: portionDesc,
      baseCalories: baseCalories,
      baseCarbsG: baseCarbsG,
      baseProteinG: baseProteinG,
      baseFatG: baseFatG,
      initialMethod: initialMethod,
      selectedMethod: selectedMethod ?? this.selectedMethod,
      portionMultiplier: nextPortion,
    );
  }
}

class AiFoodAnalysisResult {
  const AiFoodAnalysisResult({
    required this.mealType,
    required this.rawText,
    required this.items,
    required this.adjustmentAdvice,
    required this.quotaWarning,
    required this.remainingAiQuota,
    required this.fromCache,
  });

  final MealType mealType;
  final String rawText;
  final List<FoodItemDraft> items;
  final String adjustmentAdvice;
  final bool quotaWarning;
  final int remainingAiQuota;
  final bool fromCache;

  int get totalCalories => items.fold(0, (sum, i) => sum + i.scaledCalories);

  double get totalCarbsG => double.parse(
    items.fold<double>(0, (sum, i) => sum + i.scaledCarbsG).toStringAsFixed(1),
  );

  double get totalProteinG => double.parse(
    items
        .fold<double>(0, (sum, i) => sum + i.scaledProteinG)
        .toStringAsFixed(1),
  );

  double get totalFatG => double.parse(
    items.fold<double>(0, (sum, i) => sum + i.scaledFatG).toStringAsFixed(1),
  );

  factory AiFoodAnalysisResult.fromJson(
    Map<String, dynamic> json, {
    required MealType mealType,
    required String rawText,
  }) {
    final rawItems = (json['items'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(FoodItemDraft.fromJson)
        .toList();
    return AiFoodAnalysisResult(
      mealType: mealType,
      rawText: rawText,
      items: rawItems,
      adjustmentAdvice:
          json['adjustmentAdvice'] as String? ??
          'Catat porsi sesuai yang kamu makan hari ini.',
      quotaWarning: json['quotaWarning'] as bool? ?? false,
      remainingAiQuota: (json['remainingAiQuota'] as num?)?.toInt() ?? 20,
      fromCache: json['fromCache'] as bool? ?? false,
    );
  }

  AiFoodAnalysisResult copyWith({List<FoodItemDraft>? items}) {
    return AiFoodAnalysisResult(
      mealType: mealType,
      rawText: rawText,
      items: items ?? this.items,
      adjustmentAdvice: adjustmentAdvice,
      quotaWarning: quotaWarning,
      remainingAiQuota: remainingAiQuota,
      fromCache: fromCache,
    );
  }
}

class FoodLogEntry {
  const FoodLogEntry({
    required this.id,
    required this.mealType,
    required this.rawInputText,
    required this.totalCalories,
    required this.totalCarbsG,
    required this.totalProteinG,
    required this.totalFatG,
    this.aiAdvice,
    required this.loggedAt,
  });

  final String id;
  final MealType mealType;
  final String rawInputText;
  final int totalCalories;
  final double totalCarbsG;
  final double totalProteinG;
  final double totalFatG;
  final String? aiAdvice;
  final DateTime loggedAt;

  factory FoodLogEntry.fromJson(Map<String, dynamic> json) {
    return FoodLogEntry(
      id: json['id'] as String? ?? '',
      mealType: MealType.fromApi(json['mealType'] as String? ?? 'LUNCH'),
      rawInputText: json['rawInputText'] as String? ?? '',
      totalCalories: (json['totalCalories'] as num?)?.toInt() ?? 0,
      totalCarbsG: (json['totalCarbsG'] as num?)?.toDouble() ?? 0,
      totalProteinG: (json['totalProteinG'] as num?)?.toDouble() ?? 0,
      totalFatG: (json['totalFatG'] as num?)?.toDouble() ?? 0,
      aiAdvice: json['aiAdvice'] as String?,
      loggedAt:
          DateTime.tryParse(json['loggedAt'] as String? ?? '')?.toLocal() ??
          DateTime.now(),
    );
  }
}
