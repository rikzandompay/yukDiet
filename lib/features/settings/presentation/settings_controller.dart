import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/auth_storage_service.dart';
import '../../../core/services/notification_service.dart';
import '../../dashboard/presentation/dashboard_controller.dart';
import '../data/settings_repository.dart';
import '../domain/notification_preferences.dart';

final notificationPrefsControllerProvider =
    AsyncNotifierProvider<NotificationPrefsController, NotificationPreferences>(
      NotificationPrefsController.new,
    );

class NotificationPrefsController
    extends AsyncNotifier<NotificationPreferences> {
  @override
  Future<NotificationPreferences> build() async {
    return ref.read(settingsRepositoryProvider).fetchNotificationPrefs();
  }

  Future<NotificationPreferences> updatePrefs(
    NotificationPreferences next,
  ) async {
    final previous = state.valueOrNull;
    state = AsyncData(next);
    try {
      final saved = await ref
          .read(settingsRepositoryProvider)
          .saveNotificationPrefs(next);
      await ref
          .read(authStorageServiceProvider)
          .saveQuietHours(saved.quietHoursStart, saved.quietHoursEnd);

      final remainingWater = _remainingWaterMl();
      await ref
          .read(notificationServiceProvider)
          .syncSchedule(saved, remainingWaterMl: remainingWater);

      state = AsyncData(saved);
      return saved;
    } catch (e) {
      if (previous != null) {
        state = AsyncData(previous);
      }
      rethrow;
    }
  }

  int _remainingWaterMl() {
    final dash = ref.read(dashboardControllerProvider).valueOrNull;
    if (dash == null) return 0;
    final remaining = dash.target.targetWaterMl - dash.waterMl;
    return remaining > 0 ? remaining : 0;
  }
}
