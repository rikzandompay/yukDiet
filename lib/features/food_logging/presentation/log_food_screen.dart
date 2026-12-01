import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/app_snackbar.dart';
import '../../../shared/widgets/circle_icon_button.dart';
import '../../dashboard/presentation/dashboard_controller.dart';
import '../domain/food_models.dart';
import 'food_logging_controller.dart';

class LogFoodScreen extends ConsumerStatefulWidget {
  const LogFoodScreen({super.key, this.initialMeal});

  final String? initialMeal;

  @override
  ConsumerState<LogFoodScreen> createState() => _LogFoodScreenState();
}

class _LogFoodScreenState extends ConsumerState<LogFoodScreen> {
  final _aiTextController = TextEditingController();
  final _manualNameController = TextEditingController();
  final _manualCalController = TextEditingController();
  final _manualCarbsController = TextEditingController();
  final _manualProteinController = TextEditingController();
  final _manualFatController = TextEditingController();
  bool _manualMode = false;

  static const _fallbackSuggestions = [
    'Nasi putih 1 porsi dan ayam bakar',
    'Gado-gado 1 porsi',
    'Oatmeal dengan pisang 1 potong',
  ];

  @override
  void initState() {
    super.initState();
    final initial = widget.initialMeal;
    if (initial != null && initial.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ref
            .read(foodLoggingControllerProvider.notifier)
            .setMealType(MealType.fromApi(initial));
      });
    }
  }

  @override
  void dispose() {
    _aiTextController.dispose();
    _manualNameController.dispose();
    _manualCalController.dispose();
    _manualCarbsController.dispose();
    _manualProteinController.dispose();
    _manualFatController.dispose();
    super.dispose();
  }

  Future<void> _submitAi() async {
    final text = _aiTextController.text.trim();
    if (text.isEmpty) {
      AppSnackbar.show(
        context,
        'Tuliskan makanan yang ingin kamu catat terlebih dahulu.',
        isError: true,
      );
      return;
    }

    final result = await ref
        .read(foodLoggingControllerProvider.notifier)
        .analyze(text);
    if (!mounted) return;

    if (result != null) {
      context.push('/log-food/preview');
    } else {
      final err = ref.read(foodLoggingControllerProvider).errorMessage;
      AppSnackbar.show(
        context,
        err ?? 'Gagal menganalisis makanan.',
        isError: true,
      );
    }
  }

  Future<void> _submitManual() async {
    final name = _manualNameController.text.trim();
    final cal = int.tryParse(_manualCalController.text.trim());
    if (name.isEmpty || cal == null || cal <= 0 || cal > 5000) {
      AppSnackbar.show(
        context,
        'Masukkan nama makanan dan kalori antara 1 sampai 5000 kkal.',
        isError: true,
      );
      return;
    }

    final carbs =
        double.tryParse(_manualCarbsController.text.replaceAll(',', '.')) ?? 0;
    final protein =
        double.tryParse(_manualProteinController.text.replaceAll(',', '.')) ??
        0;
    final fat =
        double.tryParse(_manualFatController.text.replaceAll(',', '.')) ?? 0;

    final saved = await ref
        .read(foodLoggingControllerProvider.notifier)
        .saveManual(
          name: name,
          calories: cal,
          carbsG: carbs,
          proteinG: protein,
          fatG: fat,
        );
    if (!mounted) return;

    if (saved) {
      AppSnackbar.show(context, 'Catatan makanan tersimpan.');
      context.go('/home');
    } else {
      final err = ref.read(foodLoggingControllerProvider).errorMessage;
      AppSnackbar.show(
        context,
        err ?? 'Gagal menyimpan catatan.',
        isError: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(foodLoggingControllerProvider);
    final notifier = ref.read(foodLoggingControllerProvider.notifier);
    final frequentAsync = ref.watch(frequentFoodsProvider);
    final remainingQuota =
        ref.watch(dashboardControllerProvider).valueOrNull?.remainingAiQuota ??
        20;

    final suggestions = frequentAsync.maybeWhen(
      data: (list) => list.isNotEmpty ? list : _fallbackSuggestions,
      orElse: () => _fallbackSuggestions,
    );

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.md,
                AppSpacing.lg,
                AppSpacing.sm,
              ),
              child: Row(
                children: [
                  CircleIconButton(
                    icon: Icons.arrow_back_rounded,
                    semanticLabel: 'Kembali',
                    onPressed: () =>
                        context.canPop() ? context.pop() : context.go('/home'),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Text(
                      'Catat Makanan',
                      style: AppTextStyles.titleLg(),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.lg),
                children: [
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceMuted,
                      borderRadius: BorderRadius.circular(AppRadius.full),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: _ModePill(
                            label: 'Analisis AI',
                            selected: !_manualMode,
                            onTap: () => setState(() => _manualMode = false),
                          ),
                        ),
                        Expanded(
                          child: _ModePill(
                            label: 'Input Manual',
                            selected: _manualMode,
                            onTap: () => setState(() => _manualMode = true),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text('Waktu makan', style: AppTextStyles.titleSm()),
                  const SizedBox(height: AppSpacing.sm),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    children: MealType.values.map((meal) {
                      final selected = state.mealType == meal;
                      return ChoiceChip(
                        label: Text(meal.labelId),
                        selected: selected,
                        onSelected: (_) => notifier.setMealType(meal),
                        selectedColor: AppColors.primary,
                        backgroundColor: AppColors.surface,
                        labelStyle: AppTextStyles.label(
                          color: selected
                              ? AppColors.onPrimary
                              : AppColors.textPrimary,
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  if (!_manualMode) ...[
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Apa yang kamu makan?',
                            style: AppTextStyles.titleSm(),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Text(
                          'Kuota AI: $remainingQuota/20',
                          style: AppTextStyles.label(),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    TextField(
                      controller: _aiTextController,
                      maxLines: 4,
                      maxLength: 500,
                      decoration: InputDecoration(
                        hintText: 'Contoh: Nasi putih 1 centong, tempe goreng 2 potong, kopi susu tanpa gula, jus mangga',
                        helperText: 'Tulis jenis/cara olah & porsi langsung di sini (mis. goreng, bakar, atau es).',
                        helperMaxLines: 2,
                        helperStyle: AppTextStyles.bodySm(
                          color: const Color(0xFF555555),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text('Menu cepat', style: AppTextStyles.label()),
                    const SizedBox(height: AppSpacing.sm),
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.sm,
                      children: suggestions.map((item) {
                        return ActionChip(
                          label: Text(item),
                          backgroundColor: AppColors.surface,
                          onPressed: () {
                            final current = _aiTextController.text.trim();
                            _aiTextController.text = current.isEmpty
                                ? item
                                : '$current, $item';
                          },
                        );
                      }).toList(),
                    ),
                    if (state.errorMessage != null) ...[
                      const SizedBox(height: AppSpacing.lg),
                      AppCard(
                        color: AppColors.dangerBg,
                        borderColor: AppColors.danger.withValues(alpha: 0.4),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              state.errorMessage!,
                              style: AppTextStyles.bodySm(
                                color: AppColors.danger,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            TextButton(
                              onPressed: () =>
                                  setState(() => _manualMode = true),
                              style: TextButton.styleFrom(
                                padding: EdgeInsets.zero,
                              ),
                              child: const Text('Gunakan Input Manual'),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ] else ...[
                    Text('Nama makanan', style: AppTextStyles.titleSm()),
                    const SizedBox(height: AppSpacing.sm),
                    TextField(
                      controller: _manualNameController,
                      decoration: const InputDecoration(
                        hintText: 'Contoh: Nasi Goreng Kampung',
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Text('Total kalori', style: AppTextStyles.titleSm()),
                    const SizedBox(height: AppSpacing.sm),
                    TextField(
                      controller: _manualCalController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        hintText: '450',
                        suffixText: 'kkal',
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Text('Makro opsional', style: AppTextStyles.titleSm()),
                    const SizedBox(height: AppSpacing.sm),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _manualCarbsController,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: const InputDecoration(
                              hintText: 'Karbo',
                              suffixText: 'g',
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: TextField(
                            controller: _manualProteinController,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: const InputDecoration(
                              hintText: 'Protein',
                              suffixText: 'g',
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: TextField(
                            controller: _manualFatController,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: const InputDecoration(
                              hintText: 'Lemak',
                              suffixText: 'g',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.sm,
                AppSpacing.lg,
                AppSpacing.lg,
              ),
              child: FilledButton(
                onPressed: (_manualMode ? state.isSaving : state.isAnalyzing)
                    ? null
                    : (_manualMode ? _submitManual : _submitAi),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(54),
                  backgroundColor: AppColors.primary,
                  foregroundColor: AppColors.onPrimary,
                  shape: const StadiumBorder(),
                ),
                child: (_manualMode ? state.isSaving : state.isAnalyzing)
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.4,
                          color: AppColors.onPrimary,
                        ),
                      )
                    : Text(
                        _manualMode ? 'Simpan Manual' : 'Analisis dengan AI',
                        style: AppTextStyles.titleSm(
                          color: AppColors.onPrimary,
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ModePill extends StatelessWidget {
  const _ModePill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.surface : Colors.transparent,
      borderRadius: BorderRadius.circular(AppRadius.full),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.full),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: AppTextStyles.label(
              color: selected ? AppColors.textPrimary : AppColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}
