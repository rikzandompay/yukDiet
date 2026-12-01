import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../domain/food_models.dart';

final foodRepositoryProvider = Provider<FoodRepository>((ref) {
  return FoodRepository(ref.watch(apiClientProvider));
});

class FoodRepository {
  FoodRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<AiFoodAnalysisResult> analyzeFood({
    required MealType mealType,
    required String rawText,
  }) async {
    final json = await _apiClient.post(
      '/api/v1/food/analyze',
      body: {'mealType': mealType.apiValue, 'rawText': rawText.trim()},
    ) as Map<String, dynamic>;

    return AiFoodAnalysisResult.fromJson(
      json,
      mealType: mealType,
      rawText: rawText.trim(),
    );
  }

  Future<FoodLogEntry> saveFoodLog({
    required MealType mealType,
    required String rawInputText,
    required int totalCalories,
    required double totalCarbsG,
    required double totalProteinG,
    required double totalFatG,
    String? aiAdvice,
    required List<Map<String, dynamic>> itemsJson,
  }) async {
    final json = await _apiClient.post(
      '/api/v1/food/logs',
      body: {
        'mealType': mealType.apiValue,
        'rawInputText': rawInputText,
        'totalCalories': totalCalories,
        'totalCarbsG': totalCarbsG,
        'totalProteinG': totalProteinG,
        'totalFatG': totalFatG,
        'aiAdvice': aiAdvice,
        'itemsJson': itemsJson,
      },
    ) as Map<String, dynamic>;

    return FoodLogEntry.fromJson(json);
  }

  Future<void> deleteFoodLog(String id) async {
    await _apiClient.delete('/api/v1/food/logs/$id');
  }

  Future<List<String>> fetchFrequentFoods() async {
    try {
      final list = await _apiClient.get('/api/v1/food/frequent');
      if (list is List) {
        return list.map((e) => e.toString()).toList();
      }
      return const [];
    } catch (_) {
      return const [];
    }
  }
}
