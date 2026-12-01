import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/utils/quiet_hours.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/app_snackbar.dart';
import '../../../shared/widgets/circle_icon_button.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../../shared/widgets/loading_shimmer.dart';
import '../data/settings_repository.dart';
import '../domain/notification_preferences.dart';
import 'settings_controller.dart';

class NotificationPrefsScreen extends ConsumerWidget {
  const NotificationPrefsScreen({super.key});

  static const _dayNames = {
    1: 'Senin',
    2: 'Selasa',
    3: 'Rabu',
    4: 'Kamis',
    5: 'Jumat',
    6: 'Sabtu',
    7: 'Minggu',
  };

  Future<void> _save(
    BuildContext context,
    WidgetRef ref,
    NotificationPreferences next,
  ) async {
    try {
      await ref
          .read(notificationPrefsControllerProvider.notifier)
          .updatePrefs(next);
      if (context.mounted) {
        AppSnackbar.show(context, 'Pengaturan notifikasi disimpan.');
      }
    } catch (e) {
      if (context.mounted) {
        AppSnackbar.show(context, e.toString(), isError: true);
      }
    }
  }

  Future<String?> _pickTime(BuildContext context, String hhmm) async {
    final total = QuietHoursHelper.parseMinutes(hhmm) ?? 420;
    final initial = TimeOfDay(hour: total ~/ 60, minute: total % 60);
    final picked = await showTimePicker(context: context, initialTime: initial);
    if (picked == null) return null;
    final h = picked.hour.toString().padLeft(2, '0');
    final m = picked.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final prefsAsync = ref.watch(notificationPrefsControllerProvider);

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
                    onPressed: () {
                      AppSnackbar.hide(context);
                      if (context.canPop()) {
                        context.pop();
                      } else {
                        context.go('/home');
                      }
                    },
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Text(
                      'Pengaturan Notifikasi',
                      style: AppTextStyles.titleLg(),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: prefsAsync.when(
                loading: () => ListView(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  children: const [
                    LoadingShimmerBox(height: 110),
                    SizedBox(height: AppSpacing.md),
                    LoadingShimmerBox(height: 110),
                    SizedBox(height: AppSpacing.md),
                    LoadingShimmerBox(height: 110),
                  ],
                ),
                error: (error, _) => Center(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.xxl),
                    child: EmptyStateCard(
                      icon: Icons.notifications_off_outlined,
                      badgeColor: AppColors.dangerBg,
                      iconColor: AppColors.danger,
                      title: 'Gagal memuat preferensi',
                      subtitle: error.toString(),
                      actionLabel: 'Coba Lagi',
                      onAction: () =>
                          ref.invalidate(notificationPrefsControllerProvider),
                    ),
                  ),
                ),
                data: (prefs) => ListView(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  children: [
                    AppCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(
                              'Jadwal Makan',
                              style: AppTextStyles.titleSm(),
                            ),
                            subtitle: Text(
                              'Sarapan, makan siang, dan makan malam.',
                              style: AppTextStyles.bodySm(),
                            ),
                            value: prefs.mealReminderOn,
                            onChanged: (v) => _save(
                              context,
                              ref,
                              prefs.copyWith(mealReminderOn: v),
                            ),
                          ),
                          if (prefs.mealReminderOn) ...[
                            const Divider(height: AppSpacing.lg),
                            _TimeRow(
                              label: 'Sarapan',
                              value: prefs.breakfastTime,
                              onTap: () async {
                                final t = await _pickTime(
                                  context,
                                  prefs.breakfastTime,
                                );
                                if (t != null && context.mounted) {
                                  await _save(
                                    context,
                                    ref,
                                    prefs.copyWith(breakfastTime: t),
                                  );
                                }
                              },
                            ),
                            _TimeRow(
                              label: 'Makan Siang',
                              value: prefs.lunchTime,
                              onTap: () async {
                                final t = await _pickTime(
                                  context,
                                  prefs.lunchTime,
                                );
                                if (t != null && context.mounted) {
                                  await _save(
                                    context,
                                    ref,
                                    prefs.copyWith(lunchTime: t),
                                  );
                                }
                              },
                            ),
                            _TimeRow(
                              label: 'Makan Malam',
                              value: prefs.dinnerTime,
                              onTap: () async {
                                final t = await _pickTime(
                                  context,
                                  prefs.dinnerTime,
                                );
                                if (t != null && context.mounted) {
                                  await _save(
                                    context,
                                    ref,
                                    prefs.copyWith(dinnerTime: t),
                                  );
                                }
                              },
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    AppCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(
                              'Pengingat Minum Air',
                              style: AppTextStyles.titleSm(),
                            ),
                            subtitle: Text(
                              'Pengingat berkala di luar jam tenang.',
                              style: AppTextStyles.bodySm(),
                            ),
                            value: prefs.waterReminderOn,
                            onChanged: (v) => _save(
                              context,
                              ref,
                              prefs.copyWith(waterReminderOn: v),
                            ),
                          ),
                          if (prefs.waterReminderOn) ...[
                            const SizedBox(height: AppSpacing.xs),
                            Wrap(
                              spacing: AppSpacing.sm,
                              children: [1, 2, 3].map((hours) {
                                final selected =
                                    prefs.waterIntervalHours == hours;
                                return ChoiceChip(
                                  label: Text('Setiap $hours jam'),
                                  selected: selected,
                                  onSelected: (_) => _save(
                                    context,
                                    ref,
                                    prefs.copyWith(waterIntervalHours: hours),
                                  ),
                                  selectedColor: AppColors.waterTint,
                                );
                              }).toList(),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    AppCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(
                              'Timbang Mingguan',
                              style: AppTextStyles.titleSm(),
                            ),
                            subtitle: Text(
                              'Setiap hari ${_dayNames[prefs.weighInDayOfWeek] ?? 'Senin'} pukul 07:00.',
                              style: AppTextStyles.bodySm(),
                            ),
                            value: prefs.weighInReminderOn,
                            onChanged: (v) => _save(
                              context,
                              ref,
                              prefs.copyWith(weighInReminderOn: v),
                            ),
                          ),
                          if (prefs.weighInReminderOn)
                            Wrap(
                              spacing: AppSpacing.xs,
                              children: _dayNames.entries.map((entry) {
                                return ChoiceChip(
                                  label: Text(entry.value),
                                  selected: prefs.weighInDayOfWeek == entry.key,
                                  onSelected: (_) => _save(
                                    context,
                                    ref,
                                    prefs.copyWith(weighInDayOfWeek: entry.key),
                                  ),
                                  selectedColor: AppColors.primaryTint,
                                );
                              }).toList(),
                            ),
                          const Divider(height: AppSpacing.lg),
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(
                              'Pengingat Olahraga',
                              style: AppTextStyles.titleSm(),
                            ),
                            subtitle: Text(
                              'Rekomendasi latihan mingguan sesuai profil.',
                              style: AppTextStyles.bodySm(),
                            ),
                            value: prefs.workoutReminderOn,
                            onChanged: (v) => _save(
                              context,
                              ref,
                              prefs.copyWith(workoutReminderOn: v),
                            ),
                          ),
                          const Divider(height: AppSpacing.lg),
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(
                              'Peringatan Kuota Kalori',
                              style: AppTextStyles.titleSm(),
                            ),
                            subtitle: Text(
                              'Peringatkan jika asupan mendekati batas harian.',
                              style: AppTextStyles.bodySm(),
                            ),
                            value: prefs.quotaAlertOn,
                            onChanged: (v) => _save(
                              context,
                              ref,
                              prefs.copyWith(quotaAlertOn: v),
                            ),
                          ),
                          const Divider(height: AppSpacing.lg),
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(
                              'Pengingat Harian (24 jam)',
                              style: AppTextStyles.titleSm(),
                            ),
                            subtitle: Text(
                              'Ingatkan jika belum mencatat makanan seharian.',
                              style: AppTextStyles.bodySm(),
                            ),
                            value: prefs.reEngagementOn,
                            onChanged: (v) => _save(
                              context,
                              ref,
                              prefs.copyWith(reEngagementOn: v),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    _QuietHoursCard(
                      startHhmm: prefs.quietHoursStart,
                      endHhmm: prefs.quietHoursEnd,
                      onPickStart: () async {
                        final t = await _pickTime(
                          context,
                          prefs.quietHoursStart,
                        );
                        if (t != null && context.mounted) {
                          await _save(
                            context,
                            ref,
                            prefs.copyWith(quietHoursStart: t),
                          );
                        }
                      },
                      onPickEnd: () async {
                        final t = await _pickTime(context, prefs.quietHoursEnd);
                        if (t != null && context.mounted) {
                          await _save(
                            context,
                            ref,
                            prefs.copyWith(quietHoursEnd: t),
                          );
                        }
                      },
                    ),
                    const SizedBox(height: AppSpacing.md),
                    OutlinedButton.icon(
                      onPressed: () async {
                        try {
                          final res = await ref
                              .read(settingsRepositoryProvider)
                              .sendTestPush();
                          if (context.mounted) {
                            AppSnackbar.show(
                              context,
                              res.message,
                              isError: !res.configured || res.sentCount == 0,
                            );
                          }
                        } catch (e) {
                          if (context.mounted) {
                            AppSnackbar.show(
                              context,
                              e.toString(),
                              isError: true,
                            );
                          }
                        }
                      },
                      icon: const Icon(Icons.send_outlined),
                      label: const Text('Kirim Tes Push (FCM)'),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TimeRow extends StatelessWidget {
  const _TimeRow({
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        child: Row(
          children: [
            Expanded(child: Text(label, style: AppTextStyles.bodyMd())),
            const SizedBox(width: AppSpacing.sm),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.xs,
              ),
              decoration: BoxDecoration(
                color: AppColors.surfaceMuted,
                borderRadius: BorderRadius.circular(AppRadius.full),
              ),
              child: Text(value, style: AppTextStyles.titleSm()),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuietHoursCard extends StatelessWidget {
  const _QuietHoursCard({
    required this.startHhmm,
    required this.endHhmm,
    required this.onPickStart,
    required this.onPickEnd,
  });

  final String startHhmm;
  final String endHhmm;
  final VoidCallback onPickStart;
  final VoidCallback onPickEnd;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Jam Tenang', style: AppTextStyles.titleSm()),
          const SizedBox(height: 2),
          Text(
            'Tidak ada pengingat yang muncul selama rentang ini.',
            style: AppTextStyles.bodySm(),
          ),
          const SizedBox(height: AppSpacing.md),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.full),
            child: Row(
              children: List.generate(24, (hour) {
                final quiet = QuietHoursHelper.isWithinQuietHours(
                  minuteOfDay: hour * 60,
                  startHhmm: startHhmm,
                  endHhmm: endHhmm,
                );
                return Expanded(
                  child: Container(
                    height: 10,
                    color: quiet
                        ? AppColors.textPrimary
                        : AppColors.primarySoft,
                  ),
                );
              }),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          _TimeRow(
            label: 'Mulai Jam Tenang',
            value: startHhmm,
            onTap: onPickStart,
          ),
          _TimeRow(
            label: 'Selesai Jam Tenang',
            value: endHhmm,
            onTap: onPickEnd,
          ),
        ],
      ),
    );
  }
}
