import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/services/notification_service.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/app_snackbar.dart';
import '../../../shared/widgets/circle_icon_button.dart';
import '../../../shared/widgets/icon_badge.dart';
import '../../dashboard/presentation/dashboard_controller.dart';
import '../../settings/domain/notification_preferences.dart';
import '../../settings/presentation/settings_controller.dart';
import '../domain/notification_inbox.dart';
import 'notification_inbox_controller.dart';

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final inbox = ref.watch(notificationInboxControllerProvider);
    final prefsAsync = ref.watch(notificationPrefsControllerProvider);
    final dashboard = ref.watch(dashboardControllerProvider).valueOrNull;
    final prefs = prefsAsync.valueOrNull;

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.lg,
            AppSpacing.lg,
            AppSpacing.xxxxl,
          ),
          children: [
            Row(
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
                  child: Text('Notifikasi', style: AppTextStyles.titleLg()),
                ),
                CircleIconButton(
                  icon: Icons.tune_rounded,
                  semanticLabel: 'Pengaturan notifikasi',
                  onPressed: () => context.push('/settings/notifications'),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      await ref
                          .read(notificationServiceProvider)
                          .showTestNotification();
                    },
                    icon: const Icon(
                      Icons.notifications_active_outlined,
                      size: 18,
                    ),
                    label: const Text(
                      'Tes Notif Pop-Up',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 44),
                    ),
                  ),
                ),
                if (inbox.unreadCount > 0) ...[
                  const SizedBox(width: AppSpacing.sm),
                  TextButton(
                    onPressed: () => ref
                        .read(notificationInboxControllerProvider.notifier)
                        .markAllRead(),
                    child: const Text('Tandai dibaca'),
                  ),
                ],
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            Row(
              children: [
                Expanded(
                  child: Text('Kotak Masuk', style: AppTextStyles.titleMd()),
                ),
                if (inbox.items.isNotEmpty)
                  TextButton(
                    onPressed: () => ref
                        .read(notificationInboxControllerProvider.notifier)
                        .clearAll(),
                    child: const Text('Bersihkan'),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            if (inbox.items.isEmpty)
              AppCard(
                child: Column(
                  children: [
                    const IconBadge(
                      icon: Icons.notifications_none_rounded,
                      backgroundColor: AppColors.primaryTint,
                      foregroundColor: AppColors.primaryDeep,
                      size: 48,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      'Belum ada notifikasi masuk',
                      style: AppTextStyles.titleSm(),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Notifikasi pengingat makan, minum, kuota kalori, dan push server akan muncul di sini.',
                      textAlign: TextAlign.center,
                      style: AppTextStyles.bodySm(),
                    ),
                  ],
                ),
              )
            else
              ...inbox.items.map(
                (item) => Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: _InboxCard(
                    item: item,
                    onTap: () {
                      ref
                          .read(notificationInboxControllerProvider.notifier)
                          .markRead(item.id);
                      context.push(item.route);
                    },
                    onDelete: () => ref
                        .read(notificationInboxControllerProvider.notifier)
                        .removeItem(item.id),
                  ),
                ),
              ),
            if (dashboard != null && dashboard.quotaWarning) ...[
              const SizedBox(height: AppSpacing.md),
              AppCard(
                color: AppColors.warningBg,
                borderColor: AppColors.warning,
                onTap: () => context.go('/home'),
                child: Row(
                  children: [
                    const Icon(
                      Icons.warning_amber_rounded,
                      color: AppColors.warning,
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Peringatan Kuota Hari Ini',
                            style: AppTextStyles.titleSm(),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            dashboard.remainingCalories < 0
                                ? 'Asupan melewati batas ${AppFormatters.kcal(dashboard.remainingCalories.abs())}.'
                                : 'Sisa kalorimu tinggal ${AppFormatters.kcal(dashboard.remainingCalories)}.',
                            style: AppTextStyles.bodySm(),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.xl),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Pengingat Aktif',
                    style: AppTextStyles.titleMd(),
                  ),
                ),
                TextButton(
                  onPressed: () => context.push('/settings/notifications'),
                  child: const Text('Atur Jadwal'),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            _ActiveSchedulesCard(
              prefs: prefs ?? const NotificationPreferences(),
              loading: prefsAsync.isLoading && prefs == null,
              remainingWaterMl: dashboard == null
                  ? 0
                  : (dashboard.target.targetWaterMl - dashboard.waterMl).clamp(
                      0,
                      10000,
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InboxCard extends StatelessWidget {
  const _InboxCard({
    required this.item,
    required this.onTap,
    required this.onDelete,
  });

  final NotificationInboxItem item;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      borderColor: item.isRead ? AppColors.outline : AppColors.primary,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              IconBadge(
                icon: item.source == 'Push'
                    ? Icons.cloud_done_outlined
                    : Icons.notifications_active_outlined,
                backgroundColor: item.isRead
                    ? AppColors.surfaceMuted
                    : AppColors.primaryTint,
                foregroundColor: item.isRead
                    ? AppColors.textSecondary
                    : AppColors.primaryDeep,
              ),
              if (!item.isRead)
                Positioned(
                  right: -2,
                  top: -2,
                  child: Container(
                    width: 10,
                    height: 10,
                    decoration: const BoxDecoration(
                      color: AppColors.primary,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        item.source,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.label(
                          color: AppColors.primaryDeep,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Text(
                      AppFormatters.shortTime(item.createdAt),
                      style: AppTextStyles.bodySm(),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(item.title, style: AppTextStyles.titleSm()),
                if (item.body.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(item.body, style: AppTextStyles.bodySm()),
                ],
              ],
            ),
          ),
          IconButton(
            tooltip: 'Hapus notifikasi',
            icon: const Icon(
              Icons.close_rounded,
              color: AppColors.textSecondary,
              size: 18,
            ),
            onPressed: onDelete,
          ),
        ],
      ),
    );
  }
}

class _ActiveSchedulesCard extends StatelessWidget {
  const _ActiveSchedulesCard({
    required this.prefs,
    required this.loading,
    required this.remainingWaterMl,
  });

  final NotificationPreferences prefs;
  final bool loading;
  final int remainingWaterMl;

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const AppCard(
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
          child: Center(child: CircularProgressIndicator()),
        ),
      );
    }

    return AppCard(
      child: Column(
        children: [
          _ScheduleItemRow(
            icon: Icons.restaurant_outlined,
            title: 'Jadwal Makan',
            status: prefs.mealReminderOn
                ? '${prefs.breakfastTime} · ${prefs.lunchTime} · ${prefs.dinnerTime}'
                : 'Nonaktif',
            active: prefs.mealReminderOn,
          ),
          const Divider(height: AppSpacing.lg),
          _ScheduleItemRow(
            icon: Icons.water_drop_outlined,
            title: 'Pengingat Air',
            status: prefs.waterReminderOn
                ? 'Tiap ${prefs.waterIntervalHours} jam (sisa ${AppFormatters.ml(remainingWaterMl)})'
                : 'Nonaktif',
            active: prefs.waterReminderOn,
          ),
          const Divider(height: AppSpacing.lg),
          _ScheduleItemRow(
            icon: Icons.bedtime_outlined,
            title: 'Jam Tenang',
            status: '${prefs.quietHoursStart} - ${prefs.quietHoursEnd}',
            active: true,
          ),
        ],
      ),
    );
  }
}

class _ScheduleItemRow extends StatelessWidget {
  const _ScheduleItemRow({
    required this.icon,
    required this.title,
    required this.status,
    required this.active,
  });

  final IconData icon;
  final String title;
  final String status;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        IconBadge(
          icon: icon,
          backgroundColor: active
              ? AppColors.primaryTint
              : AppColors.surfaceMuted,
          foregroundColor: active
              ? AppColors.primaryDeep
              : AppColors.textSecondary,
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: AppTextStyles.titleSm()),
              const SizedBox(height: 2),
              Text(status, style: AppTextStyles.bodySm()),
            ],
          ),
        ),
      ],
    );
  }
}
