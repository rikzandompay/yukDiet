import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../domain/water_log.dart';

final waterRepositoryProvider = Provider<WaterRepository>((ref) {
  return WaterRepository(ref.watch(apiClientProvider));
});

class WaterRepository {
  WaterRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<List<WaterLogEntry>> fetchLogs() async {
    final json = await _apiClient.get('/api/v1/water');
    if (json is! List) return const [];
    return json
        .whereType<Map<String, dynamic>>()
        .map(WaterLogEntry.fromJson)
        .toList();
  }

  Future<WaterLogEntry> addWater(int amountMl) async {
    final json = await _apiClient.post(
      '/api/v1/water',
      body: {'amountMl': amountMl},
    ) as Map<String, dynamic>;
    return WaterLogEntry.fromJson(json);
  }

  Future<void> deleteWater(String id) async {
    await _apiClient.delete('/api/v1/water/$id');
  }
}
