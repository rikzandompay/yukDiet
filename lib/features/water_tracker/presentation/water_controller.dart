import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../dashboard/presentation/dashboard_controller.dart';
import '../data/water_repository.dart';
import '../domain/water_log.dart';

final waterControllerProvider =
    AsyncNotifierProvider<WaterController, List<WaterLogEntry>>(
      WaterController.new,
    );

class WaterController extends AsyncNotifier<List<WaterLogEntry>> {
  @override
  Future<List<WaterLogEntry>> build() async {
    return ref.read(waterRepositoryProvider).fetchLogs();
  }

  Future<WaterLogEntry> addWater(int amountMl) async {
    final entry = await ref.read(waterRepositoryProvider).addWater(amountMl);
    final current = state.valueOrNull ?? const [];
    state = AsyncData([entry, ...current]);
    ref.invalidate(dashboardControllerProvider);
    return entry;
  }

  Future<void> deleteWater(String id) async {
    await ref.read(waterRepositoryProvider).deleteWater(id);
    final current = state.valueOrNull ?? const [];
    state = AsyncData(current.where((e) => e.id != id).toList());
    ref.invalidate(dashboardControllerProvider);
  }
}
