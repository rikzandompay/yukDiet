import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../onboarding/domain/daily_target.dart';
import '../domain/weight_log.dart';

final weightRepositoryProvider = Provider<WeightRepository>((ref) {
  return WeightRepository(ref.watch(apiClientProvider));
});

class WeightRepository {
  WeightRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<List<WeightLogEntry>> fetchLogs() async {
    final json = await _apiClient.get('/api/v1/weight');
    if (json is! List) return const [];
    return json
        .whereType<Map<String, dynamic>>()
        .map(WeightLogEntry.fromJson)
        .toList();
  }

  Future<WeightPostResult> addWeight({
    required double weightKg,
    String? note,
  }) async {
    final json = await _apiClient.post(
      '/api/v1/weight',
      body: {
        'weightKg': weightKg,
        'note': (note ?? '').trim().isEmpty ? null : note!.trim(),
      },
    ) as Map<String, dynamic>;
    return WeightPostResult.fromJson(json);
  }

  Future<DailyTarget> recalibrate(double weightKg) async {
    final json = await _apiClient.post(
      '/api/v1/weight/recalibrate',
      body: {'weightKg': weightKg},
    ) as Map<String, dynamic>;
    return DailyTarget.fromJson(json);
  }
}
