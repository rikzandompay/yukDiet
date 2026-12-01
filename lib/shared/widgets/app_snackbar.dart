import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_spacing.dart';
import '../../core/constants/app_text_styles.dart';

class AppSnackbar {
  AppSnackbar._();

  static final GlobalKey<ScaffoldMessengerState> messengerKey =
      GlobalKey<ScaffoldMessengerState>();

  static ScaffoldMessengerState? _resolve(BuildContext? context) {
    final global = messengerKey.currentState;
    if (global != null) return global;
    if (context != null && context.mounted) {
      return ScaffoldMessenger.maybeOf(context);
    }
    return null;
  }

  static void hide([BuildContext? context]) {
    _resolve(context)?.hideCurrentSnackBar();
  }

  static void show(
    BuildContext context,
    String message, {
    bool isError = false,
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    final messenger = _resolve(context);
    if (messenger == null) return;

    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: isError ? AppColors.danger : AppColors.textPrimary,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.sm),
        ),
        content: Text(
          message,
          style: AppTextStyles.bodySm(color: AppColors.surface),
        ),
        action: actionLabel != null && onAction != null
            ? SnackBarAction(
                label: actionLabel,
                textColor: AppColors.primarySoft,
                onPressed: onAction,
              )
            : null,
      ),
    );
  }
}
