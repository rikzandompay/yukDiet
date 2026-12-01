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

  void removeFoodOptimistically(String id) {
    final current = state.valueOrNull;
    if (current == null) return;
    final removed = current.foodLogs.where((f) => f.id == id).firstOrNull;
    if (removed == null) return;
    final remaining = current.foodLogs.where((f) => f.id != id).toList();
    state = AsyncData(
      current.copyWith(
        foodLogs: remaining,
        consumedCalories: (current.consumedCalories - removed.totalCalories)
            .clamp(0, 100000),
        consumedCarbsG: (current.consumedCarbsG - removed.totalCarbsG).clamp(
          0.0,
          10000.0,
        ),
        consumedProteinG: (current.consumedProteinG - removed.totalProteinG)
            .clamp(0.0, 10000.0),
        consumedFatG: (current.consumedFatG - removed.totalFatG).clamp(
          0.0,
          10000.0,
        ),
      ),
    );
  }
}
