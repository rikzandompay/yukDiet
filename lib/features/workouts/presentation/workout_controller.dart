import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../dashboard/presentation/dashboard_controller.dart';
import '../data/workout_repository.dart';
import '../domain/workout_models.dart';

final workoutControllerProvider =
    AsyncNotifierProvider<WorkoutController, List<WorkoutLogEntry>>(
      WorkoutController.new,
    );

class WorkoutController extends AsyncNotifier<List<WorkoutLogEntry>> {
  @override
  Future<List<WorkoutLogEntry>> build() async {
    return ref.read(workoutRepositoryProvider).fetchLogs();
  }

  Future<WorkoutLogEntry> completeWorkout({
    required WorkoutCatalogItem item,
    required double weightKg,
  }) async {
    final entry = await ref
        .read(workoutRepositoryProvider)
        .completeWorkout(item: item, weightKg: weightKg);
    final current = state.valueOrNull ?? const [];
    state = AsyncData([entry, ...current]);
    ref.invalidate(dashboardControllerProvider);
    return entry;
  }

  Future<void> deleteWorkout(String id) async {
    await ref.read(workoutRepositoryProvider).deleteWorkout(id);
    final current = state.valueOrNull ?? const [];
    state = AsyncData(current.where((e) => e.id != id).toList());
    ref.invalidate(dashboardControllerProvider);
  }
}
