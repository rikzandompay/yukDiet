import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/utils/nutrition_calculator.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/app_snackbar.dart';
import '../../../shared/widgets/circle_icon_button.dart';
import '../../../shared/widgets/medical_disclaimer_box.dart';
import 'onboarding_controller.dart';

class ProfileStepperScreen extends ConsumerStatefulWidget {
  const ProfileStepperScreen({super.key});

  @override
  ConsumerState<ProfileStepperScreen> createState() =>
      _ProfileStepperScreenState();
}

class _ProfileStepperScreenState extends ConsumerState<ProfileStepperScreen> {
  final _nameController = TextEditingController();
  final _heightController = TextEditingController(text: '170');
  final _currentWeightController = TextEditingController(text: '68');
  final _targetWeightController = TextEditingController(text: '62');
  bool _seeded = false;

  @override
  void dispose() {
    _nameController.dispose();
    _heightController.dispose();
    _currentWeightController.dispose();
    _targetWeightController.dispose();
    super.dispose();
  }

  void _seedOnce(OnboardingDraft draft) {
    if (_seeded) return;
    _seeded = true;
    _nameController.text = draft.fullName;
    _heightController.text = draft.heightCm.toStringAsFixed(0);
    _currentWeightController.text = draft.currentWeightKg.toStringAsFixed(1);
    _targetWeightController.text = draft.targetWeightKg.toStringAsFixed(1);
  }

  Future<void> _pickBirthDate(OnboardingDraft draft) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: draft.effectiveBirthDate,
      firstDate: DateTime(1930),
      lastDate: DateTime(now.year - 13, now.month, now.day),
      locale: const Locale('id', 'ID'),
    );
    if (picked != null && mounted) {
      ref
          .read(onboardingControllerProvider.notifier)
          .updateStep1(
            fullName: _nameController.text,
            gender: draft.gender,
            birthDate: picked,
          );
    }
  }

  void _nextStep(OnboardingDraft draft) {
    final notifier = ref.read(onboardingControllerProvider.notifier);
    if (draft.step == 0) {
      notifier.updateStep1(
        fullName: _nameController.text,
        gender: draft.gender,
        birthDate: draft.effectiveBirthDate,
      );
      notifier.setStep(1);
      return;
    }

    if (draft.step == 1) {
      final h = double.tryParse(_heightController.text.replaceAll(',', '.'));
      final w = double.tryParse(
        _currentWeightController.text.replaceAll(',', '.'),
      );
      final tw = double.tryParse(
        _targetWeightController.text.replaceAll(',', '.'),
      );

      if (h == null || h < 100 || h > 250) {
        AppSnackbar.show(
          context,
          'Tinggi badan harus antara 100 sampai 250 cm.',
          isError: true,
        );
        return;
      }
      if (w == null || w < 30 || w > 300) {
        AppSnackbar.show(
          context,
          'Berat saat ini harus antara 30 sampai 300 kg.',
          isError: true,
        );
        return;
      }
      if (tw == null || tw < 30 || tw > 300) {
        AppSnackbar.show(
          context,
          'Target berat badan harus antara 30 sampai 300 kg.',
          isError: true,
        );
        return;
      }
      if ((w - tw).abs() < 0.1) {
        AppSnackbar.show(
          context,
          'Target berat badan harus berbeda dari berat saat ini.',
          isError: true,
        );
        return;
      }

      notifier.updateStep2(heightCm: h, currentWeightKg: w, targetWeightKg: tw);
      notifier.setStep(2);
      return;
    }

    _submit(notifier);
  }

  Future<void> _submit(OnboardingController notifier) async {
    final res = await notifier.submit();
    if (!mounted) return;
    if (res != null) {
      context.go('/onboarding/target');
    } else {
      final err = ref.read(onboardingControllerProvider).errorMessage;
      AppSnackbar.show(
        context,
        err ?? 'Gagal menyimpan profil. Coba lagi.',
        isError: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final draft = ref.watch(onboardingControllerProvider);
    _seedOnce(draft);
    final notifier = ref.read(onboardingControllerProvider.notifier);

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
                    onPressed: draft.step > 0
                        ? () => notifier.setStep(draft.step - 1)
                        : null,
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Row(
                      children: List.generate(3, (index) {
                        final active = index <= draft.step;
                        return Expanded(
                          child: Container(
                            height: 4,
                            margin: EdgeInsets.only(
                              right: index < 2 ? AppSpacing.xs : 0,
                            ),
                            decoration: BoxDecoration(
                              color: active
                                  ? AppColors.primary
                                  : AppColors.outline,
                              borderRadius: BorderRadius.circular(
                                AppRadius.full,
                              ),
                            ),
                          ),
                        );
                      }),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Text(
                    '${draft.step + 1} dari 3',
                    style: AppTextStyles.label(),
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpacing.xxl),
                child: switch (draft.step) {
                  0 => _Step1Identity(
                    nameController: _nameController,
                    gender: draft.gender,
                    birthDate: draft.effectiveBirthDate,
                    onGenderChanged: (gender) => notifier.updateStep1(
                      fullName: _nameController.text,
                      gender: gender,
                      birthDate: draft.effectiveBirthDate,
                    ),
                    onPickBirthDate: () => _pickBirthDate(draft),
                  ),
                  1 => _Step2BodyMetrics(
                    heightController: _heightController,
                    currentWeightController: _currentWeightController,
                    targetWeightController: _targetWeightController,
                  ),
                  _ => _Step3Activity(
                    selected: draft.activityLevel,
                    onSelect: notifier.setActivityLevel,
                  ),
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.xxl,
                AppSpacing.sm,
                AppSpacing.xxl,
                AppSpacing.xl,
              ),
              child: FilledButton(
                onPressed: draft.isSubmitting ? null : () => _nextStep(draft),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(54),
                  backgroundColor: AppColors.primary,
                  foregroundColor: AppColors.onPrimary,
                  shape: const StadiumBorder(),
                ),
                child: draft.isSubmitting
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.4,
                          color: AppColors.onPrimary,
                        ),
                      )
                    : Text(
                        draft.step == 2 ? 'Hitung Targetku' : 'Lanjut',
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

class _Step1Identity extends StatelessWidget {
  const _Step1Identity({
    required this.nameController,
    required this.gender,
    required this.birthDate,
    required this.onGenderChanged,
    required this.onPickBirthDate,
  });

  final TextEditingController nameController;
  final Gender gender;
  final DateTime birthDate;
  final ValueChanged<Gender> onGenderChanged;
  final VoidCallback onPickBirthDate;

  @override
  Widget build(BuildContext context) {
    final formattedDate = DateFormat('d MMMM yyyy', 'id_ID').format(birthDate);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Ceritakan tentangmu', style: AppTextStyles.titleLg()),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Data ini dipakai untuk menghitung kebutuhan BMR harianmu dengan akurat.',
          style: AppTextStyles.bodyMd(color: AppColors.textSecondary),
        ),
        const SizedBox(height: AppSpacing.xxl),
        Text('Nama panggilan', style: AppTextStyles.titleSm()),
        const SizedBox(height: AppSpacing.sm),
        TextField(
          controller: nameController,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(hintText: 'Contoh: Rikzan'),
        ),
        const SizedBox(height: AppSpacing.xl),
        Text('Jenis kelamin', style: AppTextStyles.titleSm()),
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: Gender.values.map((item) {
            final selected = item == gender;
            return Expanded(
              child: Padding(
                padding: EdgeInsets.only(
                  right: item == Gender.male ? AppSpacing.sm : 0,
                  left: item == Gender.female ? AppSpacing.sm : 0,
                ),
                child: AppCard(
                  color: selected ? AppColors.primaryTint : AppColors.surface,
                  borderColor: selected ? AppColors.primary : AppColors.outline,
                  onTap: () => onGenderChanged(item),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        item == Gender.male
                            ? Icons.male_rounded
                            : Icons.female_rounded,
                        color: AppColors.textPrimary,
                        size: 20,
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Text(
                        item.labelId,
                        style: AppTextStyles.titleSm(
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: AppSpacing.xl),
        Text('Tanggal lahir', style: AppTextStyles.titleSm()),
        const SizedBox(height: AppSpacing.sm),
        AppCard(
          onTap: onPickBirthDate,
          child: Row(
            children: [
              const Icon(
                Icons.cake_outlined,
                color: AppColors.textSecondary,
                size: 20,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(formattedDate, style: AppTextStyles.titleSm()),
              ),
              const Icon(
                Icons.calendar_today_outlined,
                color: AppColors.textSecondary,
                size: 18,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Step2BodyMetrics extends StatelessWidget {
  const _Step2BodyMetrics({
    required this.heightController,
    required this.currentWeightController,
    required this.targetWeightController,
  });

  final TextEditingController heightController;
  final TextEditingController currentWeightController;
  final TextEditingController targetWeightController;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Ukuran tubuh & targetmu', style: AppTextStyles.titleLg()),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Kami menggunakan angka ini untuk menetapkan defisit kalori aman dan target hidrasi harian.',
          style: AppTextStyles.bodyMd(color: AppColors.textSecondary),
        ),
        const SizedBox(height: AppSpacing.xxl),
        _MetricField(
          label: 'Tinggi badan',
          unit: 'cm',
          controller: heightController,
          hint: '170',
        ),
        const SizedBox(height: AppSpacing.lg),
        _MetricField(
          label: 'Berat badan saat ini',
          unit: 'kg',
          controller: currentWeightController,
          hint: '68',
        ),
        const SizedBox(height: AppSpacing.lg),
        _MetricField(
          label: 'Target berat badan',
          unit: 'kg',
          controller: targetWeightController,
          hint: '62',
        ),
      ],
    );
  }
}

class _MetricField extends StatelessWidget {
  const _MetricField({
    required this.label,
    required this.unit,
    required this.controller,
    required this.hint,
  });

  final String label;
  final String unit;
  final TextEditingController controller;
  final String hint;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTextStyles.titleSm()),
        const SizedBox(height: AppSpacing.sm),
        TextField(
          controller: controller,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(hintText: hint, suffixText: unit),
        ),
      ],
    );
  }
}

class _Step3Activity extends StatelessWidget {
  const _Step3Activity({required this.selected, required this.onSelect});

  final ActivityLevel selected;
  final ValueChanged<ActivityLevel> onSelect;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Seberapa aktif harimu?', style: AppTextStyles.titleLg()),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Faktor aktivitas mengalikan BMR menjadi TDEE harian.',
          style: AppTextStyles.bodyMd(color: AppColors.textSecondary),
        ),
        const SizedBox(height: AppSpacing.xl),
        ...ActivityLevel.values.map((level) {
          final isSelected = level == selected;
          return Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.md),
            child: AppCard(
              color: isSelected ? AppColors.primaryTint : AppColors.surface,
              borderColor: isSelected ? AppColors.primary : AppColors.outline,
              onTap: () => onSelect(level),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(level.labelId, style: AppTextStyles.titleSm()),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          level.descriptionId,
                          style: AppTextStyles.bodySm(),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Icon(
                    isSelected
                        ? Icons.radio_button_checked_rounded
                        : Icons.radio_button_off_rounded,
                    color: isSelected
                        ? AppColors.textPrimary
                        : AppColors.textSecondary,
                  ),
                ],
              ),
            ),
          );
        }),
        const SizedBox(height: AppSpacing.sm),
        const MedicalDisclaimerBox(),
      ],
    );
  }
}
