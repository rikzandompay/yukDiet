import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/nutrition_calculator.dart';
import '../../auth/data/auth_repository.dart';
import '../../auth/presentation/auth_controller.dart';
import '../data/onboarding_repository.dart';
import '../domain/daily_target.dart';

class OnboardingDraft {
  const OnboardingDraft({
    this.step = 0,
    this.fullName = '',
    this.gender = Gender.male,
    this.birthDate,
    this.heightCm = 170,
    this.currentWeightKg = 68,
    this.targetWeightKg = 62,
    this.activityLevel = ActivityLevel.moderate,
    this.result,
    this.isSubmitting = false,
    this.errorMessage,
  });

  final int step;
  final String fullName;
  final Gender gender;
  final DateTime? birthDate;
  final double heightCm;
  final double currentWeightKg;
  final double targetWeightKg;
  final ActivityLevel activityLevel;
  final OnboardingResult? result;
  final bool isSubmitting;
  final String? errorMessage;

  DateTime get effectiveBirthDate => birthDate ?? DateTime(1998, 5, 14);

  OnboardingDraft copyWith({
    int? step,
    String? fullName,
    Gender? gender,
    DateTime? birthDate,
    double? heightCm,
    double? currentWeightKg,
    double? targetWeightKg,
    ActivityLevel? activityLevel,
    OnboardingResult? result,
    bool? isSubmitting,
    String? errorMessage,
    bool clearError = false,
  }) {
    return OnboardingDraft(
      step: step ?? this.step,
      fullName: fullName ?? this.fullName,
      gender: gender ?? this.gender,
      birthDate: birthDate ?? this.birthDate,
      heightCm: heightCm ?? this.heightCm,
      currentWeightKg: currentWeightKg ?? this.currentWeightKg,
      targetWeightKg: targetWeightKg ?? this.targetWeightKg,
      activityLevel: activityLevel ?? this.activityLevel,
      result: result ?? this.result,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

final onboardingControllerProvider =
    NotifierProvider<OnboardingController, OnboardingDraft>(
      OnboardingController.new,
    );

class OnboardingController extends Notifier<OnboardingDraft> {
  @override
  OnboardingDraft build() {
    final user = ref.read(authControllerProvider).valueOrNull;
    return OnboardingDraft(
      fullName: user?.fullName ?? '',
      birthDate: DateTime(1998, 5, 14),
    );
  }

  void setStep(int step) {
    state = state.copyWith(step: step.clamp(0, 2), clearError: true);
  }

  void updateStep1({
    required String fullName,
    required Gender gender,
    required DateTime birthDate,
  }) {
    state = state.copyWith(
      fullName: fullName,
      gender: gender,
      birthDate: birthDate,
      clearError: true,
    );
  }

  void updateStep2({
    required double heightCm,
    required double currentWeightKg,
    required double targetWeightKg,
  }) {
    state = state.copyWith(
      heightCm: heightCm,
      currentWeightKg: currentWeightKg,
      targetWeightKg: targetWeightKg,
      clearError: true,
    );
  }

  void setActivityLevel(ActivityLevel level) {
    state = state.copyWith(activityLevel: level, clearError: true);
  }

  Future<OnboardingResult?> submit() async {
    if (state.isSubmitting) return null;
    state = state.copyWith(isSubmitting: true, clearError: true);
    try {
      final result = await ref
          .read(onboardingRepositoryProvider)
          .saveOnboarding(
            fullName: state.fullName,
            gender: state.gender,
            birthDate: state.effectiveBirthDate,
            heightCm: state.heightCm,
            currentWeightKg: state.currentWeightKg,
            targetWeightKg: state.targetWeightKg,
            activityLevel: state.activityLevel,
          );
      await ref
          .read(authRepositoryProvider)
          .markProfileCompleted(result.profile.fullName ?? state.fullName);
      ref
          .read(authControllerProvider.notifier)
          .setProfileCompleted(result.profile.fullName ?? state.fullName);
      state = state.copyWith(result: result, isSubmitting: false);
      return result;
    } catch (e) {
      state = state.copyWith(isSubmitting: false, errorMessage: e.toString());
      return null;
    }
  }
}
