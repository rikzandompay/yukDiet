import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_spacing.dart';
import '../../core/constants/app_text_styles.dart';
import '../../core/router/app_router.dart';
import '../../features/notifications/presentation/notification_inbox_controller.dart';
import 'icon_badge.dart';

class ForegroundNotificationBanner extends ConsumerWidget {
  const ForegroundNotificationBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final banner = ref.watch(
      notificationInboxControllerProvider.select((s) => s.activeBanner),
    );
    if (banner == null) return const SizedBox.shrink();

    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.sm,
          AppSpacing.md,
          0,
        ),
        child: Material(
          color: AppColors.surface,
          elevation: 8,
          shadowColor: AppColors.textPrimary.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(AppRadius.lg),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () {
              final targetRoute = banner.route;
              ref
                  .read(notificationInboxControllerProvider.notifier)
                  .markRead(banner.id);
              ref.read(appRouterProvider).push(targetRoute);
            },
            child: Container(
              decoration: BoxDecoration(
                border: Border.all(color: AppColors.outline),
                borderRadius: BorderRadius.circular(AppRadius.lg),
              ),
              child: IntrinsicHeight(
                child: Row(
                  children: [
                    Container(width: 4, color: AppColors.primary),
                    const SizedBox(width: AppSpacing.md),
                    const IconBadge(
                      icon: Icons.notifications_active_rounded,
                      backgroundColor: AppColors.primaryTint,
                      foregroundColor: AppColors.primaryDeep,
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: AppSpacing.md,
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              banner.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.titleSm(),
                            ),
                            if (banner.body.isNotEmpty) ...[
                              const SizedBox(height: 2),
                              Text(
                                banner.body,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: AppTextStyles.bodySm(),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(
                        Icons.close_rounded,
                        color: AppColors.textSecondary,
                        size: 20,
                        semanticLabel: 'Tutup notifikasi',
                      ),
                      onPressed: () => ref
                          .read(notificationInboxControllerProvider.notifier)
                          .dismissBanner(),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
