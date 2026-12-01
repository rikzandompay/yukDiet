import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/notification_service.dart';
import '../../dashboard/presentation/dashboard_controller.dart';
import '../data/food_repository.dart';
import '../domain/food_models.dart';

final frequentFoodsProvider = FutureProvider<List<String>>((ref) async {
  return ref.read(foodRepositoryProvider).fetchFrequentFoods();
});

class FoodLoggingState {
  const FoodLoggingState({
    this.mealType = MealType.lunch,
    this.draftResult,
    this.isAnalyzing = false,
    this.isSaving = false,
    this.errorMessage,
  });

  final MealType mealType;
  final AiFoodAnalysisResult? draftResult;
  final bool isAnalyzing;
  final bool isSaving;
  final String? errorMessage;

  FoodLoggingState copyWith({
    MealType? mealType,
    AiFoodAnalysisResult? draftResult,
    bool clearDraft = false,
    bool? isAnalyzing,
    bool? isSaving,
    String? errorMessage,
    bool clearError = false,
  }) {
    return FoodLoggingState(
      mealType: mealType ?? this.mealType,
      draftResult: clearDraft ? null : (draftResult ?? this.draftResult),
      isAnalyzing: isAnalyzing ?? this.isAnalyzing,
      isSaving: isSaving ?? this.isSaving,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

final foodLoggingControllerProvider =
    NotifierProvider<FoodLoggingController, FoodLoggingState>(
      FoodLoggingController.new,
    );

class FoodLoggingController extends Notifier<FoodLoggingState> {
  @override
  FoodLoggingState build() => const FoodLoggingState();

  void setMealType(MealType mealType) {
    state = state.copyWith(mealType: mealType, clearError: true);
  }

  Future<AiFoodAnalysisResult?> analyze(String rawText) async {
    final trimmed = rawText.trim();
    if (trimmed.isEmpty || state.isAnalyzing) return null;

    state = state.copyWith(
      isAnalyzing: true,
      clearError: true,
      clearDraft: true,
    );

    try {
      final result = await ref
          .read(foodRepositoryProvider)
          .analyzeFood(mealType: state.mealType, rawText: trimmed);
      state = state.copyWith(draftResult: result, isAnalyzing: false);
      return result;
    } catch (e) {
      state = state.copyWith(isAnalyzing: false, errorMessage: e.toString());
      return null;
    }
  }

  void setPortionMultiplier(int index, double multiplier) {
    final draft = state.draftResult;
    if (draft == null || index < 0 || index >= draft.items.length) return;
    final items = [...draft.items];
    items[index] = items[index].copyWith(portionMultiplier: multiplier);
    state = state.copyWith(draftResult: draft.copyWith(items: items));
  }

  void setCookingMethod(int index, CookingMethod method) {
    final draft = state.draftResult;
    if (draft == null || index < 0 || index >= draft.items.length) return;
    final items = [...draft.items];
    items[index] = items[index].copyWith(selectedMethod: method);
    state = state.copyWith(draftResult: draft.copyWith(items: items));
  }

  (int index, FoodItemDraft)? removeItemAt(int index) {
    final draft = state.draftResult;
    if (draft == null || index < 0 || index >= draft.items.length) return null;
    final items = [...draft.items];
    final removed = items.removeAt(index);
    state = state.copyWith(draftResult: draft.copyWith(items: items));
    return (index, removed);
  }

  void restoreItem(int index, FoodItemDraft item) {
    final draft = state.draftResult;
    if (draft == null) return;
    final items = [...draft.items];
    final safeIndex = index.clamp(0, items.length);
    items.insert(safeIndex, item);
    state = state.copyWith(draftResult: draft.copyWith(items: items));
  }

  Future<bool> saveDraft() async {
    final draft = state.draftResult;
    if (draft == null || draft.items.isEmpty || state.isSaving) return false;

    state = state.copyWith(isSaving: true, clearError: true);
    try {
      await ref
          .read(foodRepositoryProvider)
          .saveFoodLog(
            mealType: draft.mealType,
            rawInputText: draft.rawText,
            totalCalories: draft.totalCalories,
            totalCarbsG: draft.totalCarbsG,
            totalProteinG: draft.totalProteinG,
            totalFatG: draft.totalFatG,
            aiAdvice: draft.adjustmentAdvice,
            itemsJson: draft.items.map((i) => i.toSavedJson()).toList(),
          );
      await ref.read(notificationServiceProvider).resetReEngagement();
      ref.invalidate(dashboardControllerProvider);
      ref.invalidate(frequentFoodsProvider);
      state = state.copyWith(isSaving: false, clearDraft: true);
      return true;
    } catch (e) {
      state = state.copyWith(isSaving: false, errorMessage: e.toString());
      return false;
    }
  }

  Future<bool> saveManual({
    required String name,
    required int calories,
    double carbsG = 0,
    double proteinG = 0,
    double fatG = 0,
  }) async {
    if (state.isSaving) return false;
    state = state.copyWith(isSaving: true, clearError: true);
    try {
      await ref
          .read(foodRepositoryProvider)
          .saveFoodLog(
            mealType: state.mealType,
            rawInputText: name.trim(),
            totalCalories: calories,
            totalCarbsG: carbsG,
            totalProteinG: proteinG,
            totalFatG: fatG,
            itemsJson: [
              {
                'name': name.trim(),
                'portionDesc': '1 porsi manual',
                'cookingMethod': 'Manual',
                'calories': calories,
                'carbsG': carbsG,
                'proteinG': proteinG,
                'fatG': fatG,
              },
            ],
          );
      await ref.read(notificationServiceProvider).resetReEngagement();
      ref.invalidate(dashboardControllerProvider);
      ref.invalidate(frequentFoodsProvider);
      state = state.copyWith(isSaving: false);
      return true;
    } catch (e) {
      state = state.copyWith(isSaving: false, errorMessage: e.toString());
      return false;
    }
  }

  Future<void> deleteFoodLog(String id) async {
    await ref.read(foodRepositoryProvider).deleteFoodLog(id);
    ref.invalidate(dashboardControllerProvider);
  }
}
