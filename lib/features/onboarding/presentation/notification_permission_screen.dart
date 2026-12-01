import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/services/fcm_service.dart';
import '../../../core/services/notification_service.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/icon_badge.dart';
import '../../settings/domain/notification_preferences.dart';
import 'onboarding_controller.dart';

class NotificationPermissionScreen extends ConsumerStatefulWidget {
  const NotificationPermissionScreen({super.key});

  @override
  ConsumerState<NotificationPermissionScreen> createState() =>
      _NotificationPermissionScreenState();
}

class _NotificationPermissionScreenState
    extends ConsumerState<NotificationPermissionScreen> {
  bool _mealOn = true;
  bool _waterOn = true;
  bool _workoutWeighOn = true;
  bool _submitting = false;

  Future<void> _enableAndFinish() async {
    if (_submitting) return;
    setState(() => _submitting = true);

    final notificationService = ref.read(notificationServiceProvider);
    final fcmService = ref.read(fcmServiceProvider);
    final targetWater =
        ref.read(onboardingControllerProvider).result?.target.targetWaterMl ??
        2000;

    await notificationService.initialize();
    await notificationService.requestPermissions();
    await notificationService.syncSchedule(
      NotificationPreferences(
        mealReminderOn: _mealOn,
        waterReminderOn: _waterOn,
        weighInReminderOn: _workoutWeighOn,
        workoutReminderOn: _workoutWeighOn,
      ),
      remainingWaterMl: targetWater,
    );
    await fcmService.syncDeviceToken();

    if (!mounted) return;
    setState(() => _submitting = false);
    context.go('/home');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.xxl),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: (constraints.maxHeight - AppSpacing.xxl * 2).clamp(
                    0.0,
                    double.infinity,
                  ),
                ),
                child: IntrinsicHeight(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        'Jangan lewatkan jadwal dietmu',
                        style: AppTextStyles.titleLg(),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        'Pengingat berjalan lokal di perangkatmu tanpa boros baterai dan menghormati jam tenang (22:00 sampai 06:00).',
                        style: AppTextStyles.bodyMd(
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xxl),
                      _PreviewTile(
                        icon: Icons.restaurant_outlined,
                        badgeBg: AppColors.primaryTint,
                        badgeFg: AppColors.primaryDeep,
                        title: 'Jadwal Makan',
                        subtitle: 'Sarapan, makan siang, dan makan malam.',
                        value: _mealOn,
                        onChanged: (v) => setState(() => _mealOn = v),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      _PreviewTile(
                        icon: Icons.water_drop_outlined,
                        badgeBg: AppColors.waterTint,
                        badgeFg: AppColors.water,
                        title: 'Pengingat Minum Air',
                        subtitle: 'Berkala setiap 2 jam di luar jam tenang.',
                        value: _waterOn,
                        onChanged: (v) => setState(() => _waterOn = v),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      _PreviewTile(
                        icon: Icons.fitness_center_outlined,
                        badgeBg: AppColors.carbsTint,
                        badgeFg: AppColors.carbs,
                        title: 'Timbang & Olahraga Mingguan',
                        subtitle: 'Check-in berat badan dan pengingat latihan.',
                        value: _workoutWeighOn,
                        onChanged: (v) => setState(() => _workoutWeighOn = v),
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      const Spacer(),
                      FilledButton(
                        onPressed: _submitting ? null : _enableAndFinish,
                        style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(54),
                          backgroundColor: AppColors.primary,
                          foregroundColor: AppColors.onPrimary,
                          shape: const StadiumBorder(),
                        ),
                        child: _submitting
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.4,
                                  color: AppColors.onPrimary,
                                ),
                              )
                            : Text(
                                'Aktifkan Pengingat',
                                style: AppTextStyles.titleSm(
                                  color: AppColors.onPrimary,
                                ),
                              ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      TextButton(
                        onPressed: _submitting
                            ? null
                            : () => context.go('/home'),
                        child: Text(
                          'Nanti Saja',
                          style: AppTextStyles.titleSm(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _PreviewTile extends StatelessWidget {
  const _PreviewTile({
    required this.icon,
    required this.badgeBg,
    required this.badgeFg,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final Color badgeBg;
  final Color badgeFg;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Row(
        children: [
          IconBadge(
            icon: icon,
            backgroundColor: badgeBg,
            foregroundColor: badgeFg,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppTextStyles.titleSm()),
                const SizedBox(height: 2),
                Text(subtitle, style: AppTextStyles.bodySm()),
              ],
            ),
          ),
          Switch(value: value, onChanged: onChanged),
        ],
      ),
    );
  }
}
