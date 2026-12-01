import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../domain/workout_models.dart';

final workoutRepositoryProvider = Provider<WorkoutRepository>((ref) {
  return WorkoutRepository(ref.watch(apiClientProvider));
});

class WorkoutRepository {
  WorkoutRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<List<WorkoutLogEntry>> fetchLogs() async {
    final json = await _apiClient.get('/api/v1/workouts');
    if (json is! List) return const [];
    return json
        .whereType<Map<String, dynamic>>()
        .map(WorkoutLogEntry.fromJson)
        .toList();
  }

  Future<WorkoutLogEntry> completeWorkout({
    required WorkoutCatalogItem item,
    required double weightKg,
  }) async {
    final estimatedBurned = item.estimateBurned(weightKg);
    final json = await _apiClient.post(
      '/api/v1/workouts',
      body: {
        'workoutKey': item.key,
        'workoutTitle': item.title,
        'category': item.category.apiValue,
        'durationMinutes': item.durationMinutes,
        'estimatedCaloriesBurned': estimatedBurned,
      },
    ) as Map<String, dynamic>;
    return WorkoutLogEntry.fromJson(json);
  }

  Future<void> deleteWorkout(String id) async {
    await _apiClient.delete('/api/v1/workouts/$id');
  }
}
