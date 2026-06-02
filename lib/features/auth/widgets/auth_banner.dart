import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../utils/auth_colors.dart';

class AuthBanner extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final bool isSuccess;

  const AuthBanner.error({super.key, required this.title, required this.message})
      : icon = Icons.error_outline_rounded,
        isSuccess = false;

  const AuthBanner.success({super.key, required this.title, required this.message})
      : icon = Icons.check_circle_outline_rounded,
        isSuccess = true;

  @override
  Widget build(BuildContext context) {
    final colors = AuthColors.of(context);
    final accent = isSuccess
        ? (colors.isLight ? AppColors.successLight : AppColors.successDark)
        : (colors.isLight ? AppColors.errorLight : AppColors.errorDark);

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: colors.isLight ? 0.08 : 0.12),
        borderRadius: BorderRadius.circular(AppSpacing.sm + 4),
        border: Border.all(color: accent.withValues(alpha: 0.3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: accent),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTextStyles.labelMedium.copyWith(
                    color: accent,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  message,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: accent.withValues(alpha: 0.9),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
