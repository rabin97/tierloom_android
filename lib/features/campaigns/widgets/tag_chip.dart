import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../utils/campaign_colors.dart';

/// Small colored chip used for campaign type labels and niche tags.
/// Shared between [CampaignCard] and [CampaignDetailsBody].
class TagChip extends StatelessWidget {
  const TagChip({super.key, required this.label, required this.colors});

  final String label;
  final CampaignColors colors;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.accentSoft,
        borderRadius: BorderRadius.circular(AppRadius.full),
        border: Border.all(color: colors.accentBorder),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        child: Text(
          label,
          style: AppTextStyles.labelSmall.copyWith(
            color: colors.accentText,
            fontWeight: FontWeight.w800,
            letterSpacing: 0,
          ),
        ),
      ),
    );
  }
}
