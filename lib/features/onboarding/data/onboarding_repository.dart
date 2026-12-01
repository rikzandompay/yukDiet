import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/nutrition_calculator.dart';
import '../domain/daily_target.dart';

final onboardingRepositoryProvider = Provider<OnboardingRepository>((ref) {
  return OnboardingRepository(ref.watch(apiClientProvider));
});

class OnboardingRepository {
  OnboardingRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<OnboardingResult?> fetchProfile() async {
    try {
      final json = await _apiClient.get('/api/v1/profile');
      if (json is! Map<String, dynamic>) return null;
      return OnboardingResult.fromJson(json);
    } catch (_) {
      return null;
    }
  }

  Future<OnboardingResult> saveOnboarding({
    required String fullName,
    required Gender gender,
    required DateTime birthDate,
    required double heightCm,
    required double currentWeightKg,
    required double targetWeightKg,
    required ActivityLevel activityLevel,
    String timezone = 'Asia/Jakarta',
  }) async {
    final json = await _apiClient.put(
      '/api/v1/onboarding',
      body: {
        'fullName': fullName.trim().isEmpty ? null : fullName.trim(),
        'gender': gender.apiValue,
        'birthDate': AppFormatters.isoDate(birthDate),
        'heightCm': heightCm,
        'currentWeightKg': currentWeightKg,
        'targetWeightKg': targetWeightKg,
        'activityLevel': activityLevel.apiValue,
        'timezone': timezone,
      },
    ) as Map<String, dynamic>;

    return OnboardingResult.fromJson(json);
  }
}
