import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'app_colors.dart';
import 'app_text_styles.dart';
import 'app_spacing.dart';

/// Tierloom [ThemeData] factory.
///
/// Usage:
/// ```dart
/// MaterialApp(
///   theme:      AppTheme.light,
///   darkTheme:  AppTheme.dark,
///   themeMode:  themeProvider.themeMode, // default: ThemeMode.system
/// )
/// ```
abstract final class AppTheme {
  static ThemeData get light => _build(Brightness.light);
  static ThemeData get dark => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final isLight = brightness == Brightness.light;
    final cs = _colorScheme(brightness);
    final tt = _textTheme(cs);

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: cs,
      textTheme: tt,

      // ── Scaffold ────────────────────────────────────────────────────
      // Use the page-level background (#F8FAFC light / #09121A dark),
      // which is slightly different from the card surface (#FFFFFF / #101316).
      scaffoldBackgroundColor: isLight
          ? AppColors.backgroundLight
          : AppColors.backgroundDark,

      // ── AppBar ──────────────────────────────────────────────────────
      appBarTheme: AppBarTheme(
        backgroundColor: cs.surface,
        foregroundColor: cs.onSurface,
        elevation: 0,
        scrolledUnderElevation: 1,
        shadowColor: AppColors.black.withValues(alpha: 0.06),
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        titleTextStyle: AppTextStyles.titleLarge.copyWith(
          color: cs.onSurface,
        ),
        systemOverlayStyle: isLight
            ? SystemUiOverlayStyle.dark.copyWith(
                statusBarColor: Colors.transparent,
                systemNavigationBarColor: cs.surface,
              )
            : SystemUiOverlayStyle.light.copyWith(
                statusBarColor: Colors.transparent,
                systemNavigationBarColor: cs.surface,
              ),
        shape: Border(
          bottom: BorderSide(
            color: cs.outlineVariant,
            width: 0.5,
          ),
        ),
      ),

      // ── Card ────────────────────────────────────────────────────────
      cardTheme: CardThemeData(
        color: isLight ? AppColors.cardLight : AppColors.cardDark,
        elevation: 0,
        margin: EdgeInsets.zero,
        shadowColor: AppColors.black.withValues(alpha: 0.06),
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          side: BorderSide(
            color: cs.outlineVariant,
            width: 0.5,
          ),
        ),
      ),

      // ── Buttons ─────────────────────────────────────────────────────
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: cs.primary,
          foregroundColor: cs.onPrimary,
          disabledBackgroundColor: isLight
              ? const Color(0xFFD1C9F0)
              : const Color(0xFF2D1F4A),
          disabledForegroundColor: isLight
              ? const Color(0xFF8B7EC8)
              : const Color(0xFF6B5AA0),
          elevation: 0,
          shadowColor: Colors.transparent,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.sm + 4, // 12 dp
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          textStyle: AppTextStyles.labelLarge,
        ),
      ),

      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: cs.primary,
          side: BorderSide(color: cs.primary, width: 1.5),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.sm + 4,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          textStyle: AppTextStyles.labelLarge,
        ),
      ),

      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: cs.primary,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          textStyle: AppTextStyles.labelLarge,
        ),
      ),

      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: cs.primary,
          foregroundColor: cs.onPrimary,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.sm + 4,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          textStyle: AppTextStyles.labelLarge,
        ),
      ),

      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          foregroundColor: cs.onSurfaceVariant,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
        ),
      ),

      // ── Input ────────────────────────────────────────────────────────
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isLight
            ? AppColors.surfaceLight
            : AppColors.surfaceElevatedDark,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.md,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide(color: cs.outline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide(color: cs.outline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide(color: cs.primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide(color: cs.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide(color: cs.error, width: 1.5),
        ),
        labelStyle: AppTextStyles.bodyMedium.copyWith(
          color: cs.onSurfaceVariant,
        ),
        hintStyle: AppTextStyles.bodyMedium.copyWith(
          color: isLight
              ? AppColors.textTertiaryLight
              : AppColors.textTertiaryDark,
        ),
        floatingLabelStyle: AppTextStyles.bodySmall.copyWith(
          color: cs.primary,
        ),
        errorStyle: AppTextStyles.bodySmall.copyWith(color: cs.error),
        prefixIconColor: WidgetStateColor.resolveWith((states) =>
            states.contains(WidgetState.focused)
                ? cs.primary
                : cs.onSurfaceVariant),
        suffixIconColor: WidgetStateColor.resolveWith((states) =>
            states.contains(WidgetState.focused)
                ? cs.primary
                : cs.onSurfaceVariant),
      ),

      // ── Navigation ───────────────────────────────────────────────────
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: cs.surface,
        indicatorColor: cs.primary.withValues(alpha: 0.12),
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        iconTheme: WidgetStateProperty.resolveWith((states) => IconThemeData(
              color: states.contains(WidgetState.selected)
                  ? cs.primary
                  : cs.onSurfaceVariant,
              size: 24,
            )),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? AppTextStyles.labelSmall.copyWith(
                  color: cs.primary,
                  fontWeight: FontWeight.w700,
                )
              : AppTextStyles.labelSmall.copyWith(
                  color: cs.onSurfaceVariant,
                ),
        ),
        overlayColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.pressed)) {
            return cs.primary.withValues(alpha: 0.12);
          }
          if (states.contains(WidgetState.hovered)) {
            return cs.primary.withValues(alpha: 0.08);
          }
          return Colors.transparent;
        }),
      ),

      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: cs.surface,
        selectedItemColor: cs.primary,
        unselectedItemColor: cs.onSurfaceVariant,
        selectedLabelStyle:
            AppTextStyles.labelSmall.copyWith(fontWeight: FontWeight.w700),
        unselectedLabelStyle: AppTextStyles.labelSmall,
        type: BottomNavigationBarType.fixed,
        elevation: 0,
      ),

      // ── Divider ──────────────────────────────────────────────────────
      dividerTheme: DividerThemeData(
        color: cs.outlineVariant,
        thickness: 0.5,
        space: 0,
      ),

      // ── Chip ─────────────────────────────────────────────────────────
      chipTheme: ChipThemeData(
        backgroundColor: isLight
            ? AppColors.surfaceElevatedLight
            : AppColors.surfaceElevatedDark,
        selectedColor: cs.primary.withValues(alpha: 0.12),
        disabledColor: cs.onSurface.withValues(alpha: 0.04),
        side: BorderSide(color: cs.outlineVariant),
        labelStyle: AppTextStyles.labelMedium.copyWith(color: cs.onSurface),
        secondaryLabelStyle:
            AppTextStyles.labelMedium.copyWith(color: cs.primary),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.xs,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.xl),
        ),
        showCheckmark: false,
        iconTheme: IconThemeData(color: cs.onSurfaceVariant, size: 18),
      ),

      // ── Switch / Checkbox / Radio ─────────────────────────────────────
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) =>
            states.contains(WidgetState.selected)
                ? cs.onPrimary
                : cs.onSurfaceVariant),
        trackColor: WidgetStateProperty.resolveWith((states) =>
            states.contains(WidgetState.selected)
                ? cs.primary
                : cs.outline),
        trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
      ),

      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) =>
            states.contains(WidgetState.selected)
                ? cs.primary
                : Colors.transparent),
        checkColor: WidgetStateProperty.all(cs.onPrimary),
        side: BorderSide(color: cs.outline, width: 1.5),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.xs),
        ),
      ),

      radioTheme: RadioThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) =>
            states.contains(WidgetState.selected)
                ? cs.primary
                : cs.onSurfaceVariant),
      ),

      // ── FAB ──────────────────────────────────────────────────────────
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: cs.primary,
        foregroundColor: cs.onPrimary,
        elevation: AppElevation.md,
        highlightElevation: AppElevation.lg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.xl),
        ),
      ),

      // ── Slider ───────────────────────────────────────────────────────
      sliderTheme: SliderThemeData(
        activeTrackColor: cs.primary,
        inactiveTrackColor: cs.outline,
        thumbColor: cs.primary,
        overlayColor: cs.primary.withValues(alpha: 0.12),
        valueIndicatorColor: cs.primary,
        valueIndicatorTextStyle:
            AppTextStyles.labelSmall.copyWith(color: cs.onPrimary),
      ),

      // ── Progress ──────────────────────────────────────────────────────
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: cs.primary,
        linearTrackColor: cs.primary.withValues(alpha: 0.12),
        circularTrackColor: Colors.transparent,
      ),

      // ── TabBar ───────────────────────────────────────────────────────
      tabBarTheme: TabBarThemeData(
        labelColor: cs.primary,
        unselectedLabelColor: cs.onSurfaceVariant,
        labelStyle:
            AppTextStyles.labelLarge.copyWith(fontWeight: FontWeight.w700),
        unselectedLabelStyle: AppTextStyles.labelLarge,
        indicatorColor: cs.primary,
        indicatorSize: TabBarIndicatorSize.label,
        dividerColor: cs.outlineVariant,
        dividerHeight: 0.5,
        overlayColor:
            WidgetStateProperty.all(cs.primary.withValues(alpha: 0.08)),
      ),

      // ── ListTile ──────────────────────────────────────────────────────
      listTileTheme: ListTileThemeData(
        tileColor: Colors.transparent,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.xs,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        titleTextStyle: AppTextStyles.bodyLarge.copyWith(
          color: cs.onSurface,
          fontWeight: FontWeight.w500,
        ),
        subtitleTextStyle:
            AppTextStyles.bodySmall.copyWith(color: cs.onSurfaceVariant),
        leadingAndTrailingTextStyle:
            AppTextStyles.bodySmall.copyWith(color: cs.onSurfaceVariant),
        iconColor: cs.onSurfaceVariant,
      ),

      // ── Dialogs / Sheets ──────────────────────────────────────────────
      dialogTheme: DialogThemeData(
        backgroundColor: isLight ? AppColors.cardLight : AppColors.cardDark,
        surfaceTintColor: Colors.transparent,
        elevation: AppElevation.xl,
        shadowColor: AppColors.black.withValues(alpha: 0.12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.xl),
          side: BorderSide(color: cs.outlineVariant, width: 0.5),
        ),
        titleTextStyle:
            AppTextStyles.titleLarge.copyWith(color: cs.onSurface),
        contentTextStyle:
            AppTextStyles.bodyMedium.copyWith(color: cs.onSurfaceVariant),
      ),

      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: isLight ? AppColors.surfaceLight : AppColors.surfaceDark,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadius.xl),
          ),
        ),
        dragHandleColor: isLight ? AppColors.borderLight : AppColors.borderDark,
      ),

      // ── Popup / Menus ─────────────────────────────────────────────────
      popupMenuTheme: PopupMenuThemeData(
        color: isLight ? AppColors.cardLight : AppColors.cardDark,
        elevation: AppElevation.lg,
        shadowColor: AppColors.black.withValues(alpha: 0.12),
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          side: BorderSide(color: cs.outlineVariant, width: 0.5),
        ),
        textStyle: AppTextStyles.bodyMedium.copyWith(color: cs.onSurface),
        labelTextStyle: WidgetStateProperty.all(
          AppTextStyles.bodyMedium.copyWith(color: cs.onSurface),
        ),
      ),

      menuTheme: MenuThemeData(
        style: MenuStyle(
          backgroundColor: WidgetStatePropertyAll(
            isLight ? AppColors.cardLight : AppColors.cardDark,
          ),
          surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
          elevation: const WidgetStatePropertyAll(AppElevation.lg),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.lg),
              side: BorderSide(color: cs.outlineVariant, width: 0.5),
            ),
          ),
        ),
      ),

      // ── SnackBar ─────────────────────────────────────────────────────
      snackBarTheme: SnackBarThemeData(
        backgroundColor: isLight
            ? AppColors.surfaceDark
            : AppColors.surfaceElevatedDark,
        contentTextStyle:
            AppTextStyles.bodyMedium.copyWith(color: AppColors.textPrimaryDark),
        actionTextColor: cs.primary,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        behavior: SnackBarBehavior.floating,
        elevation: AppElevation.xl,
      ),

      // ── Badge ────────────────────────────────────────────────────────
      badgeTheme: const BadgeThemeData(
        backgroundColor: AppColors.primary,
        textColor: AppColors.onPrimary,
        smallSize: 8,
        largeSize: 20,
      ),

      // ── Tooltip ───────────────────────────────────────────────────────
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: isLight
              ? AppColors.textPrimaryLight.withValues(alpha: 0.9)
              : AppColors.surfaceElevatedDark,
          borderRadius: BorderRadius.circular(AppRadius.sm),
        ),
        textStyle: AppTextStyles.bodySmall.copyWith(
          color: isLight ? AppColors.white : AppColors.textPrimaryDark,
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        waitDuration: const Duration(milliseconds: 500),
      ),

      // ── Icon ─────────────────────────────────────────────────────────
      iconTheme: IconThemeData(color: cs.onSurfaceVariant, size: 24),
      primaryIconTheme: const IconThemeData(color: AppColors.onPrimary, size: 24),
    );
  }

  // ── ColorScheme ────────────────────────────────────────────────────────

  static ColorScheme _colorScheme(Brightness brightness) {
    final isLight = brightness == Brightness.light;
    return ColorScheme(
      brightness: brightness,

      // Primary
      primary: AppColors.primary,
      onPrimary: AppColors.onPrimary,
      primaryContainer: isLight
          ? AppColors.primaryContainerLight
          : AppColors.primaryContainerDark,
      onPrimaryContainer: isLight
          ? AppColors.onPrimaryContainerLight
          : AppColors.onPrimaryContainerDark,

      // Secondary (Tierloom Cyan)
      secondary: AppColors.secondary,
      onSecondary: AppColors.onSecondary,
      secondaryContainer: isLight
          ? AppColors.secondaryContainerLight
          : AppColors.secondaryContainerDark,
      onSecondaryContainer: isLight
          ? AppColors.onSecondaryContainerLight
          : AppColors.onSecondaryContainerDark,

      // Tertiary (Warning / Amber)
      tertiary: isLight ? AppColors.warningLight : AppColors.warningDark,
      onTertiary: isLight ? AppColors.white : AppColors.black,
      tertiaryContainer: isLight
          ? AppColors.warningContainerLight
          : AppColors.warningContainerDark,
      onTertiaryContainer: isLight
          ? const Color(0xFF4A2E00)
          : const Color(0xFFFFD099),

      // Error
      error: isLight ? AppColors.errorLight : AppColors.errorDark,
      onError: AppColors.white,
      errorContainer: isLight
          ? AppColors.errorContainerLight
          : AppColors.errorContainerDark,
      onErrorContainer: isLight
          ? const Color(0xFF410002)
          : const Color(0xFFFFDAD6),

      // Surface hierarchy
      surface: isLight ? AppColors.surfaceLight : AppColors.surfaceDark,
      onSurface: isLight
          ? AppColors.textPrimaryLight
          : AppColors.textPrimaryDark,
      surfaceContainerHighest: isLight
          ? AppColors.surfaceElevatedLight
          : AppColors.surfaceElevatedDark,
      surfaceContainerHigh: isLight
          ? AppColors.cardLight
          : AppColors.cardDark,
      surfaceContainer: isLight
          ? AppColors.backgroundLight
          : AppColors.backgroundDark,
      surfaceContainerLow: isLight
          ? AppColors.backgroundLight
          : AppColors.surfaceDark,
      surfaceContainerLowest: isLight
          ? AppColors.white
          : AppColors.backgroundDark,
      onSurfaceVariant: isLight
          ? AppColors.textSecondaryLight
          : AppColors.textSecondaryDark,

      // Outline
      outline: isLight ? AppColors.borderLight : AppColors.borderDark,
      outlineVariant: isLight
          ? const Color(0xFFE8EDF0)
          : const Color(0xFF1C2228),

      // Misc
      shadow: AppColors.black,
      scrim: AppColors.black,
      inverseSurface: isLight ? AppColors.surfaceDark : AppColors.surfaceLight,
      onInverseSurface: isLight
          ? AppColors.textPrimaryDark
          : AppColors.textPrimaryLight,
      inversePrimary: isLight
          ? const Color(0xFFCBB8FF)
          : AppColors.primary,
      surfaceTint: AppColors.primary,
    );
  }

  // ── TextTheme ──────────────────────────────────────────────────────────

  static TextTheme _textTheme(ColorScheme cs) => TextTheme(
        displayLarge: AppTextStyles.displayLarge.copyWith(color: cs.onSurface),
        displayMedium:
            AppTextStyles.displayMedium.copyWith(color: cs.onSurface),
        displaySmall: AppTextStyles.displaySmall.copyWith(color: cs.onSurface),
        headlineLarge:
            AppTextStyles.headlineLarge.copyWith(color: cs.onSurface),
        headlineMedium:
            AppTextStyles.headlineMedium.copyWith(color: cs.onSurface),
        headlineSmall:
            AppTextStyles.headlineSmall.copyWith(color: cs.onSurface),
        titleLarge: AppTextStyles.titleLarge.copyWith(color: cs.onSurface),
        titleMedium: AppTextStyles.titleMedium.copyWith(color: cs.onSurface),
        titleSmall: AppTextStyles.titleSmall.copyWith(color: cs.onSurface),
        bodyLarge: AppTextStyles.bodyLarge.copyWith(color: cs.onSurface),
        bodyMedium: AppTextStyles.bodyMedium.copyWith(color: cs.onSurface),
        bodySmall:
            AppTextStyles.bodySmall.copyWith(color: cs.onSurfaceVariant),
        labelLarge: AppTextStyles.labelLarge.copyWith(color: cs.onSurface),
        labelMedium:
            AppTextStyles.labelMedium.copyWith(color: cs.onSurfaceVariant),
        labelSmall:
            AppTextStyles.labelSmall.copyWith(color: cs.onSurfaceVariant),
      );
}
