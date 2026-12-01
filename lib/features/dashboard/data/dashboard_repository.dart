import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/utils/formatters.dart';
import '../domain/dashboard_summary.dart';

final dashboardRepositoryProvider = Provider<DashboardRepository>((ref) {
  return DashboardRepository(ref.watch(apiClientProvider));
});

class DashboardRepository {
  DashboardRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<DashboardSummary> fetchDashboard(DateTime date) async {
    final json = await _apiClient.get(
      '/api/v1/dashboard',
      queryParameters: {'date': AppFormatters.isoDate(date)},
    ) as Map<String, dynamic>;
    return DashboardSummary.fromJson(json);
  }
}
