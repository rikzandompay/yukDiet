import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/auth_storage_service.dart';
import '../../../core/utils/nutrition_calculator.dart';
import '../../dashboard/presentation/dashboard_controller.dart';
import '../data/weight_repository.dart';
import '../domain/weight_log.dart';

final weightControllerProvider =
    AsyncNotifierProvider<WeightController, List<WeightLogEntry>>(
      WeightController.new,
    );

class WeightController extends AsyncNotifier<List<WeightLogEntry>> {
  @override
  Future<List<WeightLogEntry>> build() async {
    return ref.read(weightRepositoryProvider).fetchLogs();
  }

  Future<WeightPostResult> addWeight({
    required double weightKg,
    String? note,
  }) async {
    final result = await ref
        .read(weightRepositoryProvider)
        .addWeight(weightKg: weightKg, note: note);
    ref.invalidateSelf();
    ref.invalidate(dashboardControllerProvider);
    return result;
  }

  bool shouldPromptRecalibration(WeightPostResult result) {
    if (!result.shouldRecalibrate || result.proposedTarget == null) {
      return false;
    }
    final (snoozedAt, deltaKg) = ref
        .read(authStorageServiceProvider)
        .getRecalibrationSnooze();
    return !NutritionCalculator.isRecalibrationSnoozed(
      snoozedAt: snoozedAt,
      currentDeltaKg: result.deltaFromCalibrationKg,
      snoozedDeltaKg: deltaKg,
    );
  }

  Future<void> confirmRecalibration(double weightKg) async {
    await ref.read(weightRepositoryProvider).recalibrate(weightKg);
    await ref.read(authStorageServiceProvider).clearRecalibrationSnooze();
    ref.invalidate(dashboardControllerProvider);
  }

  Future<void> snoozeRecalibration(double deltaKg) async {
    await ref.read(authStorageServiceProvider).saveRecalibrationSnooze(deltaKg);
  }
}
