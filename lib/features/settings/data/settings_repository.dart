import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../domain/notification_preferences.dart';

final settingsRepositoryProvider = Provider<SettingsRepository>((ref) {
  return SettingsRepository(ref.watch(apiClientProvider));
});

class SettingsRepository {
  SettingsRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<NotificationPreferences> fetchNotificationPrefs() async {
    final json = await _apiClient.get(
      '/api/v1/notifications/preferences',
    ) as Map<String, dynamic>;
    return NotificationPreferences.fromJson(json);
  }

  Future<NotificationPreferences> saveNotificationPrefs(
    NotificationPreferences prefs,
  ) async {
    final json = await _apiClient.put(
      '/api/v1/notifications/preferences',
      body: prefs.toJson(),
    ) as Map<String, dynamic>;
    return NotificationPreferences.fromJson(json);
  }

  Future<({bool configured, int sentCount, String message})>
  sendTestPush() async {
    final json = await _apiClient.post(
      '/api/v1/notifications/test-push',
    ) as Map<String, dynamic>;
    return (
      configured: json['configured'] as bool? ?? false,
      sentCount: (json['sentCount'] as num?)?.toInt() ?? 0,
      message:
          json['message'] as String? ?? 'Permintaan tes push selesai diproses.',
    );
  }
}
