import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/dashboard_repository.dart';
import '../domain/dashboard_summary.dart';

final selectedDashboardDateProvider = StateProvider<DateTime>((ref) {
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day);
});

final dashboardControllerProvider =
    AsyncNotifierProvider<DashboardController, DashboardSummary>(
      DashboardController.new,
    );

class DashboardController extends AsyncNotifier<DashboardSummary> {
  @override
  Future<DashboardSummary> build() async {
    final date = ref.watch(selectedDashboardDateProvider);
    return ref.read(dashboardRepositoryProvider).fetchDashboard(date);
  }

  Future<void> refresh() async {
    ref.invalidateSelf();
    await future;
  }

  void selectDate(DateTime date) {
    final normalized = DateTime(date.year, date.month, date.day);
    ref.read(selectedDashboardDateProvider.notifier).state = normalized;
  }
}
