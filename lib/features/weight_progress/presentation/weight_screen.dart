import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/app_snackbar.dart';
import '../../../shared/widgets/bottom_nav_bar.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../../shared/widgets/icon_badge.dart';
import '../../../shared/widgets/loading_shimmer.dart';
import '../../dashboard/presentation/dashboard_controller.dart';
import '../../onboarding/domain/daily_target.dart';
import '../domain/weight_log.dart';
import 'weight_controller.dart';

class WeightScreen extends ConsumerStatefulWidget {
  const WeightScreen({super.key, this.openAddOnStart = false});

  final bool openAddOnStart;

  @override
  ConsumerState<WeightScreen> createState() => _WeightScreenState();
}

class _WeightScreenState extends ConsumerState<WeightScreen> {
  bool _openedInitial = false;

  @override
  void initState() {
    super.initState();
    if (widget.openAddOnStart) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_openedInitial) {
          _openedInitial = true;
          _openAddWeightSheet();
        }
      });
    }
  }

  Future<void> _openAddWeightSheet() async {
    final latest = ref.read(weightControllerProvider).valueOrNull?.firstOrNull;
    final profileWeight =
        ref
            .read(dashboardControllerProvider)
            .valueOrNull
            ?.profile
            .currentWeightKg ??
        68.0;

    final weightCtrl = TextEditingController(
      text: (latest?.weightKg ?? profileWeight).toStringAsFixed(1),
    );
    final noteCtrl = TextEditingController();

    final submitted = await showModalBottomSheet<WeightPostResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
      ),
      builder: (sheetCtx) {
        var saving = false;
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                AppSpacing.xxl,
                AppSpacing.xl,
                AppSpacing.xxl,
                MediaQuery.viewInsetsOf(ctx).bottom + AppSpacing.xxl,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Catat Berat Badan', style: AppTextStyles.titleLg()),
                  const SizedBox(height: AppSpacing.md),
                  TextField(
                    controller: weightCtrl,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Berat saat ini',
                      suffixText: 'kg',
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextField(
                    controller: noteCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Catatan (opsional)',
                      hintText: 'Contoh: Pagi sebelum sarapan',
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  FilledButton(
                    onPressed: saving
                        ? null
                        : () async {
                            final weight = double.tryParse(
                              weightCtrl.text.replaceAll(',', '.'),
                            );
                            if (weight == null || weight < 30 || weight > 300) {
                              AppSnackbar.show(
                                context,
                                'Masukkan berat antara 30 sampai 300 kg.',
                                isError: true,
                              );
                              return;
                            }
                            setModalState(() => saving = true);
                            try {
                              final res = await ref
                                  .read(weightControllerProvider.notifier)
                                  .addWeight(
                                    weightKg: weight,
                                    note: noteCtrl.text,
                                  );
                              if (ctx.mounted) Navigator.of(ctx).pop(res);
                            } catch (e) {
                              if (ctx.mounted) {
                                setModalState(() => saving = false);
                              }
                              if (mounted) {
                                AppSnackbar.show(
                                  context,
                                  e.toString(),
                                  isError: true,
                                );
                              }
                            }
                          },
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(52),
                      backgroundColor: AppColors.primary,
                      foregroundColor: AppColors.onPrimary,
                      shape: const StadiumBorder(),
                    ),
                    child: saving
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.4,
                              color: AppColors.onPrimary,
                            ),
                          )
                        : Text(
                            'Simpan Berat',
                            style: AppTextStyles.titleSm(
                              color: AppColors.onPrimary,
                            ),
                          ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );

    weightCtrl.dispose();
    noteCtrl.dispose();

    if (submitted != null && mounted) {
      AppSnackbar.show(
        context,
        'Berat ${AppFormatters.kg(submitted.log.weightKg)} tersimpan.',
      );
      final notifier = ref.read(weightControllerProvider.notifier);
      if (notifier.shouldPromptRecalibration(submitted) &&
          submitted.proposedTarget != null) {
        await showModalBottomSheet<void>(
          context: context,
          backgroundColor: AppColors.surface,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(AppRadius.xl),
            ),
          ),
          builder: (recalCtx) => RecalibrationSheet(
            newWeightKg: submitted.log.weightKg,
            proposedTarget: submitted.proposedTarget!,
            onConfirm: () async {
              await notifier.confirmRecalibration(submitted.log.weightKg);
              if (recalCtx.mounted) Navigator.of(recalCtx).pop();
              if (mounted) {
                AppSnackbar.show(context, 'Target kalori berhasil diperbarui.');
              }
            },
            onSnooze: () async {
              await notifier.snoozeRecalibration(
                submitted.deltaFromCalibrationKg,
              );
              if (recalCtx.mounted) Navigator.of(recalCtx).pop();
            },
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final weightAsync = ref.watch(weightControllerProvider);
    final profile = ref.watch(dashboardControllerProvider).valueOrNull?.profile;

    return Scaffold(
      backgroundColor: AppColors.bg,
      bottomNavigationBar: const AppBottomNavBar(currentPath: '/progress'),
      body: SafeArea(
        child: weightAsync.when(
          loading: () => ListView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            children: const [
              LoadingShimmerBox(height: 44),
              SizedBox(height: AppSpacing.lg),
              LoadingShimmerBox(height: 220, radius: AppRadius.lg),
              SizedBox(height: AppSpacing.md),
              LoadingShimmerBox(height: 80, radius: AppRadius.lg),
            ],
          ),
          error: (error, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.xxl),
              child: EmptyStateCard(
                icon: Icons.show_chart_rounded,
                badgeColor: AppColors.dangerBg,
                iconColor: AppColors.danger,
                title: 'Gagal memuat progres berat',
                subtitle: error.toString(),
                actionLabel: 'Coba Lagi',
                onAction: () => ref.invalidate(weightControllerProvider),
              ),
            ),
          ),
          data: (logs) {
            final currentKg =
                logs.firstOrNull?.weightKg ?? profile?.currentWeightKg ?? 68;
            final targetKg = profile?.targetWeightKg ?? 62;
            final diffKg = (currentKg - targetKg).abs();

            return RefreshIndicator(
              onRefresh: () async {
                ref.invalidate(weightControllerProvider);
                await ref.read(weightControllerProvider.future);
              },
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.lg),
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Progres Berat', style: AppTextStyles.titleLg()),
                      FilledButton.icon(
                        onPressed: _openAddWeightSheet,
                        icon: const Icon(Icons.add_rounded, size: 18),
                        label: const Text('Catat'),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: AppColors.onPrimary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Row(
                    children: [
                      Expanded(
                        child: _WeightStatCard(
                          label: 'Saat Ini',
                          value: AppFormatters.kg(currentKg),
                          tint: AppColors.weightTint,
                          accent: AppColors.weight,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: _WeightStatCard(
                          label: 'Target',
                          value: AppFormatters.kg(targetKg),
                          tint: AppColors.primaryTint,
                          accent: AppColors.primaryDeep,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: _WeightStatCard(
                          label: 'Selisih',
                          value: AppFormatters.kg(diffKg),
                          tint: AppColors.surfaceMuted,
                          accent: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  if (logs.length >= 2) ...[
                    AppCard(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.md,
                        AppSpacing.xl,
                        AppSpacing.lg,
                        AppSpacing.md,
                      ),
                      child: SizedBox(
                        height: 200,
                        child: _WeightLineChart(
                          logs: logs.reversed.toList(),
                          targetWeightKg: targetKg,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                  ],
                  Text('Riwayat Timbang', style: AppTextStyles.titleMd()),
                  const SizedBox(height: AppSpacing.sm),
                  if (logs.isEmpty)
                    EmptyStateCard(
                      icon: Icons.monitor_weight_outlined,
                      badgeColor: AppColors.weightTint,
                      iconColor: AppColors.weight,
                      title: 'Belum ada riwayat timbang',
                      subtitle: 'Catat berat badan secara rutin untuk memantau tren dan kalibrasi kuota kalori.',
                      actionLabel: 'Catat Berat Sekarang',
                      onAction: _openAddWeightSheet,
                    )
                  else
                    ...logs.map((entry) {
                      final dateLabel = DateFormat(
                        'd MMM yyyy, HH:mm',
                        'id_ID',
                      ).format(entry.loggedAt);
                      return Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                        child: AppCard(
                          padding: const EdgeInsets.all(AppSpacing.md),
                          child: Row(
                            children: [
                              const IconBadge(
                                icon: Icons.monitor_weight_outlined,
                                backgroundColor: AppColors.weightTint,
                                foregroundColor: AppColors.weight,
                              ),
                              const SizedBox(width: AppSpacing.md),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      AppFormatters.kg(entry.weightKg),
                                      style: AppTextStyles.titleSm(),
                                    ),
                                    Text(
                                      entry.note != null &&
                                              entry.note!.isNotEmpty
                                          ? '$dateLabel | ${entry.note}'
                                          : dateLabel,
                                      style: AppTextStyles.bodySm(),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class RecalibrationSheet extends StatelessWidget {
  const RecalibrationSheet({
    super.key,
    required this.newWeightKg,
    required this.proposedTarget,
    required this.onConfirm,
    required this.onSnooze,
  });

  final double newWeightKg;
  final DailyTarget proposedTarget;
  final VoidCallback onConfirm;
  final VoidCallback onSnooze;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Perbarui Target Kalori?', style: AppTextStyles.titleLg()),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Beratmu sekarang ${AppFormatters.kg(newWeightKg)} (berubah minimal 2 kg sejak kalibrasi terakhir). Target kalori barumu disarankan menjadi ${AppFormatters.kcal(proposedTarget.targetCalories)}.',
              style: AppTextStyles.bodyMd(color: AppColors.textSecondary),
            ),
            const SizedBox(height: AppSpacing.xl),
            FilledButton(
              onPressed: onConfirm,
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.onPrimary,
                shape: const StadiumBorder(),
              ),
              child: Text(
                'Perbarui Target',
                style: AppTextStyles.titleSm(color: AppColors.onPrimary),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            TextButton(
              onPressed: onSnooze,
              child: Text(
                'Ingatkan 7 Hari Lagi',
                style: AppTextStyles.titleSm(color: AppColors.textSecondary),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WeightStatCard extends StatelessWidget {
  const _WeightStatCard({
    required this.label,
    required this.value,
    required this.tint,
    required this.accent,
  });

  final String label;
  final String value;
  final Color tint;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: tint,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: AppTextStyles.label(color: accent)),
          const SizedBox(height: AppSpacing.xs),
          Text(value, style: AppTextStyles.titleSm()),
        ],
      ),
    );
  }
}

class _WeightLineChart extends StatelessWidget {
  const _WeightLineChart({required this.logs, required this.targetWeightKg});

  final List<WeightLogEntry> logs;
  final double targetWeightKg;

  @override
  Widget build(BuildContext context) {
    final spots = List.generate(
      logs.length,
      (i) => FlSpot(i.toDouble(), logs[i].weightKg),
    );
    final weights = [...logs.map((e) => e.weightKg), targetWeightKg];
    final minY = (weights.reduce((a, b) => a < b ? a : b) - 2).floorToDouble();
    final maxY = (weights.reduce((a, b) => a > b ? a : b) + 2).ceilToDouble();

    return LineChart(
      LineChartData(
        minY: minY,
        maxY: maxY,
        gridData: const FlGridData(show: false),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(),
          rightTitles: const AxisTitles(),
          bottomTitles: const AxisTitles(),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 40,
              getTitlesWidget: (val, _) =>
                  Text(val.toStringAsFixed(0), style: AppTextStyles.bodySm()),
            ),
          ),
        ),
        extraLinesData: ExtraLinesData(
          horizontalLines: [
            HorizontalLine(
              y: targetWeightKg,
              color: AppColors.primaryDeep,
              strokeWidth: 1.5,
              dashArray: [6, 4],
            ),
          ],
        ),
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: true,
            color: AppColors.weight,
            barWidth: 3,
            dotData: const FlDotData(show: true),
            belowBarData: BarAreaData(
              show: true,
              color: AppColors.weightTint.withValues(alpha: 0.6),
            ),
          ),
        ],
      ),
    );
  }
}
