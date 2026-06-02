import 'package:flutter/material.dart';

import '../../../core/theme/app_text_styles.dart';
import '../utils/campaign_helpers.dart';

/// Wraps its [child] in a [Theme] that applies the campaign font-fallback stack
/// to all text themes, buttons, and the app-bar title.
class CampaignTypography extends StatelessWidget {
  const CampaignTypography({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme.apply(
      fontFamilyFallback: campaignFontFallback,
    );

    return Theme(
      data: theme.copyWith(
        textTheme: textTheme,
        appBarTheme: theme.appBarTheme.copyWith(
          titleTextStyle: theme.appBarTheme.titleTextStyle?.copyWith(
            fontFamilyFallback: campaignFontFallback,
          ),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: theme.filledButtonTheme.style?.copyWith(
            textStyle: WidgetStatePropertyAll(
              AppTextStyles.labelLarge.copyWith(
                fontFamilyFallback: campaignFontFallback,
              ),
            ),
          ),
        ),
        textButtonTheme: TextButtonThemeData(
          style: theme.textButtonTheme.style?.copyWith(
            textStyle: WidgetStatePropertyAll(
              AppTextStyles.labelLarge.copyWith(
                fontFamilyFallback: campaignFontFallback,
              ),
            ),
          ),
        ),
      ),
      child: DefaultTextStyle.merge(
        style: AppTextStyles.bodyMedium.copyWith(
          fontFamilyFallback: campaignFontFallback,
        ),
        child: child,
      ),
    );
  }
}
