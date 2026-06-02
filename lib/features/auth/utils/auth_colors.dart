import 'package:flutter/services.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';

class AuthColors {
  final bool isLight;
  final Color background;
  final Color card;
  final Color roleCard;
  final Color inputFill;
  final Color cardBorder;
  final Color inputBorder;
  final Color innerHighlight;
  final Color gridLine;
  final Color cardGridLine;
  final Color cyanWash;
  final Color amberWash;
  final Color purpleWash;
  final Color textPrimary;
  final Color textSecondary;
  final Color textTertiary;
  final Color shadow;
  final List<Color> pageGradient;
  final List<Color> cardGradient;

  const AuthColors({
    required this.isLight,
    required this.background,
    required this.card,
    required this.roleCard,
    required this.inputFill,
    required this.cardBorder,
    required this.inputBorder,
    required this.innerHighlight,
    required this.gridLine,
    required this.cardGridLine,
    required this.cyanWash,
    required this.amberWash,
    required this.purpleWash,
    required this.textPrimary,
    required this.textSecondary,
    required this.textTertiary,
    required this.shadow,
    required this.pageGradient,
    required this.cardGradient,
  });

  factory AuthColors.of(BuildContext context) {
    final isLight = Theme.of(context).brightness == Brightness.light;

    return AuthColors(
      isLight: isLight,
      background: isLight
          ? AppColors.backgroundLight
          : AppColors.backgroundDark,
      card: isLight ? AppColors.cardLight : const Color(0xFF0F1A2E),
      roleCard: isLight
          ? AppColors.surfaceElevatedLight.withValues(alpha: 0.55)
          : Colors.transparent,
      inputFill: isLight
          ? AppColors.surfaceElevatedLight
          : const Color(0xFF0D1525),
      cardBorder: isLight
          ? AppColors.borderLight.withValues(alpha: 0.8)
          : Colors.white.withValues(alpha: 0.06),
      inputBorder: isLight
          ? AppColors.borderLight.withValues(alpha: 0.9)
          : Colors.white.withValues(alpha: 0.05),
      innerHighlight: isLight
          ? Colors.white.withValues(alpha: 0.55)
          : Colors.white.withValues(alpha: 0.08),
      gridLine: AppColors.textTertiaryLight.withValues(
        alpha: isLight ? 0.026 : 0.045,
      ),
      cardGridLine: AppColors.textTertiaryLight.withValues(
        alpha: isLight ? 0.028 : 0.035,
      ),
      cyanWash: AppColors.secondary.withValues(alpha: isLight ? 0.15 : 0.11),
      amberWash: AppColors.warningLight.withValues(
        alpha: isLight ? 0.12 : 0.08,
      ),
      purpleWash: AppColors.primary.withValues(alpha: isLight ? 0.1 : 0.1),
      textPrimary: isLight
          ? AppColors.textPrimaryLight
          : AppColors.textPrimaryDark,
      textSecondary: isLight
          ? AppColors.textSecondaryLight
          : AppColors.textSecondaryDark,
      textTertiary: isLight
          ? AppColors.textTertiaryLight
          : AppColors.textTertiaryDark,
      shadow: AppColors.black.withValues(alpha: isLight ? 0.08 : 0.35),
      pageGradient: isLight
          ? const [
              AppColors.backgroundLight,
              Color(0xFFF8FAFC),
              Color(0xFFF3F6FB),
            ]
          : const [
              AppColors.backgroundDark,
              Color(0xFF071019),
              Color(0xFF08111C),
            ],
      cardGradient: isLight
          ? const [Color(0xFFFEFCF8), Color(0xFFFBF7F0), Color(0xFFF7F2EB)]
          : const [Color(0xF20F1A2E), Color(0xF20D182B), Color(0xFA0A1220)],
    );
  }

  SystemUiOverlayStyle get systemOverlayStyle {
    final base = isLight
        ? SystemUiOverlayStyle.dark
        : SystemUiOverlayStyle.light;

    return base.copyWith(
      statusBarColor: background,
      systemNavigationBarColor: background,
      systemNavigationBarIconBrightness: isLight
          ? Brightness.dark
          : Brightness.light,
    );
  }
}
