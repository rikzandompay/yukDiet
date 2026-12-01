import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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
import 'water_controller.dart';

class WaterScreen extends ConsumerStatefulWidget {
  const WaterScreen({super.key});

  @override
  ConsumerState<WaterScreen> createState() => _WaterScreenState();
}

class _WaterScreenState extends ConsumerState<WaterScreen> {
  bool _submitting = false;

  Future<void> _addAmount(int amountMl) async {
    if (_submitting) return;
    setState(() => _submitting = true);
    try {
      await ref.read(waterControllerProvider.notifier).addWater(amountMl);
      if (!mounted) return;
      AppSnackbar.show(context, '+${AppFormatters.ml(amountMl)} tercatat.');
    } catch (e) {
      if (!mounted) return;
      AppSnackbar.show(context, e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _openCustomAmountDialog() async {
    final result = await showDialog<int>(
      context: context,
      builder: (_) => const _CustomAmountDialog(),
    );
    if (result != null && mounted) {
      await _addAmount(result);
    }
  }

  @override
  Widget build(BuildContext context) {
    final waterAsync = ref.watch(waterControllerProvider);
    final targetWaterMl =
        ref
            .watch(dashboardControllerProvider)
            .valueOrNull
            ?.target
            .targetWaterMl ??
        2000;

    return Scaffold(
      backgroundColor: AppColors.bg,
      bottomNavigationBar: const AppBottomNavBar(currentPath: '/water'),
      body: SafeArea(
        child: waterAsync.when(
          loading: () => ListView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            children: const [
              LoadingShimmerBox(height: 44),
              SizedBox(height: AppSpacing.lg),
              LoadingShimmerBox(height: 240, radius: AppRadius.lg),
              SizedBox(height: AppSpacing.md),
              LoadingShimmerBox(height: 80, radius: AppRadius.lg),
            ],
          ),
          error: (error, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.xxl),
              child: EmptyStateCard(
                icon: Icons.water_drop_outlined,
                badgeColor: AppColors.dangerBg,
                iconColor: AppColors.danger,
                title: 'Gagal memuat data hidrasi',
                subtitle: error.toString(),
                actionLabel: 'Coba Lagi',
                onAction: () => ref.invalidate(waterControllerProvider),
              ),
            ),
          ),
          data: (logs) {
            final totalMl = logs.fold<int>(0, (sum, e) => sum + e.amountMl);
            final ratio = targetWaterMl > 0
                ? (totalMl / targetWaterMl).clamp(0.0, 1.0)
                : 0.0;
            final reduceMotion = MediaQuery.disableAnimationsOf(context);

            return RefreshIndicator(
              onRefresh: () async {
                ref.invalidate(waterControllerProvider);
                await ref.read(waterControllerProvider.future);
              },
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.lg,
                  AppSpacing.lg,
                  AppSpacing.xxxxl,
                ),
                children: [
                  Text('Hidrasi Harian', style: AppTextStyles.titleLg()),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Target harian dihitung dari berat badanmu.',
                    style: AppTextStyles.bodySm(),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  AppCard(
                    padding: const EdgeInsets.all(AppSpacing.xxl),
                    child: Column(
                      children: [
                        _WaterGlass(ratio: ratio, reduceMotion: reduceMotion),
                        const SizedBox(height: AppSpacing.lg),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.baseline,
                            textBaseline: TextBaseline.alphabetic,
                            children: [
                              Text(
                                AppFormatters.ml(totalMl),
                                style: AppTextStyles.displayMd(),
                              ),
                              Text(
                                ' / ${AppFormatters.ml(targetWaterMl)}',
                                style: AppTextStyles.titleSm(
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xl),
                        Row(
                          children: [
                            Expanded(
                              child: FilledButton(
                                onPressed: _submitting
                                    ? null
                                    : () => _addAmount(250),
                                style: FilledButton.styleFrom(
                                  backgroundColor: AppColors.waterTint,
                                  foregroundColor: AppColors.water,
                                  minimumSize: const Size(0, 48),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: AppSpacing.xs,
                                  ),
                                ),
                                child: const FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    '+250 ml',
                                    maxLines: 1,
                                    softWrap: false,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: FilledButton(
                                onPressed: _submitting
                                    ? null
                                    : () => _addAmount(500),
                                style: FilledButton.styleFrom(
                                  backgroundColor: AppColors.primary,
                                  foregroundColor: AppColors.onPrimary,
                                  minimumSize: const Size(0, 48),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: AppSpacing.xs,
                                  ),
                                ),
                                child: const FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    '+500 ml',
                                    maxLines: 1,
                                    softWrap: false,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: OutlinedButton(
                                onPressed: _submitting
                                    ? null
                                    : _openCustomAmountDialog,
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size(0, 48),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: AppSpacing.xs,
                                  ),
                                ),
                                child: const FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    'Lainnya',
                                    maxLines: 1,
                                    softWrap: false,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  Text('Riwayat Hari Ini', style: AppTextStyles.titleMd()),
                  const SizedBox(height: AppSpacing.sm),
                  if (logs.isEmpty)
                    const EmptyStateCard(
                      icon: Icons.local_drink_outlined,
                      badgeColor: AppColors.waterTint,
                      iconColor: AppColors.water,
                      title: 'Belum ada catatan minum',
                      subtitle: 'Tekan tombol +250 ml atau +500 ml setiap kali kamu minum air.',
                    )
                  else
                    ...logs.map((entry) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                        child: AppCard(
                          padding: const EdgeInsets.all(AppSpacing.md),
                          child: Row(
                            children: [
                              const IconBadge(
                                icon: Icons.water_drop_rounded,
                                backgroundColor: AppColors.waterTint,
                                foregroundColor: AppColors.water,
                              ),
                              const SizedBox(width: AppSpacing.md),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      AppFormatters.ml(entry.amountMl),
                                      style: AppTextStyles.titleSm(),
                                    ),
                                    Text(
                                      AppFormatters.shortTime(entry.loggedAt),
                                      style: AppTextStyles.bodySm(),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                tooltip: 'Hapus catatan air',
                                icon: const Icon(
                                  Icons.delete_outline_rounded,
                                  color: AppColors.textSecondary,
                                ),
                                onPressed: () async {
                                  await ref
                                      .read(waterControllerProvider.notifier)
                                      .deleteWater(entry.id);
                                  if (!context.mounted) return;
                                  AppSnackbar.show(
                                    context,
                                    'Catatan ${AppFormatters.ml(entry.amountMl)} dihapus.',
                                    actionLabel: 'Urungkan',
                                    onAction: () => ref
                                        .read(waterControllerProvider.notifier)
                                        .addWater(entry.amountMl),
                                  );
                                },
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

class _WaterGlass extends StatelessWidget {
  const _WaterGlass({required this.ratio, required this.reduceMotion});

  final double ratio;
  final bool reduceMotion;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: reduceMotion ? ratio : 0, end: ratio),
      duration: reduceMotion
          ? Duration.zero
          : const Duration(milliseconds: 500),
      curve: Curves.easeOutCubic,
      builder: (context, animatedRatio, _) {
        return Container(
          width: 112,
          height: 140,
          decoration: BoxDecoration(
            color: AppColors.waterTint.withValues(alpha: 0.45),
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(
              color: AppColors.water.withValues(alpha: 0.4),
              width: 2,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            alignment: Alignment.bottomCenter,
            children: [
              FractionallySizedBox(
                heightFactor: animatedRatio,
                widthFactor: 1,
                child: ColoredBox(
                  color: AppColors.water.withValues(alpha: 0.78),
                ),
              ),
              Center(
                child: Text(
                  '${(animatedRatio * 100).round()}%',
                  style: AppTextStyles.titleLg(
                    color: animatedRatio > 0.55
                        ? AppColors.surface
                        : AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _CustomAmountDialog extends StatefulWidget {
  const _CustomAmountDialog();

  @override
  State<_CustomAmountDialog> createState() => _CustomAmountDialogState();
}

class _CustomAmountDialogState extends State<_CustomAmountDialog> {
  final _controller = TextEditingController();
  String? _errorText;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final val = int.tryParse(_controller.text.trim());
    if (val == null || val < 50 || val > 2000) {
      setState(() => _errorText = 'Masukkan antara 50 sampai 2000 ml.');
      return;
    }
    Navigator.of(context).pop(val);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Tambah Jumlah Air'),
      content: TextField(
        controller: _controller,
        autofocus: true,
        keyboardType: TextInputType.number,
        onChanged: (_) {
          if (_errorText != null) setState(() => _errorText = null);
        },
        decoration: InputDecoration(
          hintText: 'Contoh: 350',
          suffixText: 'ml',
          errorText: _errorText,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Tambah')),
      ],
    );
  }
}
