import 'package:flutter/material.dart';

import '../../../core/theme/app_text_styles.dart';
import '../data/campaign_models.dart';
import '../utils/campaign_colors.dart';
import '../utils/campaign_helpers.dart';

/// Rounded-square avatar showing the brand logo or initials fallback.
/// Used in both the campaign card and the details screen.
class BrandAvatar extends StatelessWidget {
  const BrandAvatar({
    super.key,
    required this.campaign,
    required this.colors,
    required this.size,
  });

  final CampaignRecord campaign;
  final CampaignColors colors;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        color: colors.footer,
        border: Border.all(color: colors.border),
      ),
      child: campaign.brandLogoUrl == null
          ? Center(
              child: Text(
                campaignInitials(campaign.brand),
                style: AppTextStyles.titleSmall.copyWith(
                  color: colors.textPrimary,
                  letterSpacing: 0,
                ),
              ),
            )
          : Image.network(
              campaign.brandLogoUrl!,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => Center(
                child: Text(
                  campaignInitials(campaign.brand),
                  style: AppTextStyles.titleSmall.copyWith(
                    color: colors.textPrimary,
                    letterSpacing: 0,
                  ),
                ),
              ),
            ),
    );
  }
}
