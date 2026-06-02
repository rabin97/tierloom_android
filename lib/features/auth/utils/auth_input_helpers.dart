import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import 'auth_colors.dart';

/// Builds the standard [InputDecoration] used across all auth form fields.
InputDecoration authInputDecoration(
  BuildContext context, {
  required String hint,
  required IconData prefixIcon,
  Widget? suffixIcon,
}) {
  final colors = AuthColors.of(context);
  final errorColor = colors.isLight
      ? AppColors.errorLight
      : AppColors.errorDark;

  return InputDecoration(
    hintText: hint,
    hintStyle: AppTextStyles.bodyMedium.copyWith(color: colors.textTertiary),
    filled: true,
    fillColor: colors.inputFill,
    prefixIcon: Icon(prefixIcon, size: 18, color: colors.textTertiary),
    prefixIconConstraints: const BoxConstraints(minWidth: 48, minHeight: 48),
    suffixIcon: suffixIcon,
    contentPadding: const EdgeInsets.symmetric(
      horizontal: AppSpacing.md,
      vertical: 14,
    ),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppSpacing.sm + 4),
      borderSide: BorderSide(color: colors.inputBorder),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppSpacing.sm + 4),
      borderSide: BorderSide(color: colors.inputBorder),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppSpacing.sm + 4),
      borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
    ),
    errorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppSpacing.sm + 4),
      borderSide: BorderSide(color: errorColor),
    ),
    focusedErrorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppSpacing.sm + 4),
      borderSide: BorderSide(color: errorColor, width: 1.5),
    ),
    errorStyle: AppTextStyles.labelSmall.copyWith(
      color: errorColor,
      height: 1.4,
    ),
  );
}

/// Returns the [TextStyle] applied to auth form field input text.
TextStyle fieldTextStyle(BuildContext context) {
  final colors = AuthColors.of(context);
  return AppTextStyles.bodyMedium.copyWith(color: colors.textPrimary);
}

/// Minimal [ButtonStyle] for secondary text actions (e.g. "Forgot password?").
ButtonStyle get authTextButtonStyle {
  return TextButton.styleFrom(
    padding: const EdgeInsets.symmetric(
      horizontal: AppSpacing.xs,
      vertical: AppSpacing.xs,
    ),
    minimumSize: Size.zero,
    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
  );
}

/// Pops back toward [LoginScreen]. [SignUpScreen] and [ForgotPasswordScreen]
/// are always pushed on top of [LoginScreen], so [canPop] is true in practice.
/// The [popUntilFirst] fallback handles deep-linked cold-starts.
void goBackToSignIn(BuildContext context) {
  final navigator = Navigator.of(context);
  if (navigator.canPop()) {
    navigator.pop();
    return;
  }
  // Deep-link edge case: nothing to pop — return to the root route.
  navigator.popUntil((route) => route.isFirst);
}
