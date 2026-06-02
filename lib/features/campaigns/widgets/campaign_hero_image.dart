import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../data/campaign_models.dart';
import '../utils/campaign_colors.dart';

/// Full-width hero image (or gradient fallback) shown at the top of a
/// [CampaignCard] and [CampaignDetailsBody].
class CampaignHeroImage extends StatelessWidget {
  const CampaignHeroImage({
    super.key,
    required this.campaign,
    required this.colors,
    required this.height,
  });

  final CampaignRecord campaign;
  final CampaignColors colors;
  final double height;

  @override
  Widget build(BuildContext context) {
    final imageUrl = campaign.campaignImageUrl ?? campaign.brandCoverImageUrl;

    return SizedBox(
      height: height,
      width: double.infinity,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (imageUrl != null)
            Image.network(
              imageUrl,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => _CampaignGradient(colors: colors),
            )
          else
            _CampaignGradient(colors: colors),
          DecoratedBox(
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.16),
            ),
          ),
          Positioned(
            left: 12,
            top: 12,
            child: _HeroBadge(label: campaign.typeLabel),
          ),
          Positioned(
            right: 12,
            top: 12,
            child: _HeroBadge(
              label: campaign.status,
              live: campaign.status == 'OPEN',
            ),
          ),
        ],
      ),
    );
  }
}

class _CampaignGradient extends StatelessWidget {
  const _CampaignGradient({required this.colors});

  final CampaignColors colors;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [colors.gradientStart, colors.gradientMid, colors.accent],
        ),
      ),
    );
  }
}

class _HeroBadge extends StatelessWidget {
  const _HeroBadge({required this.label, this.live = false});

  final String label;
  final bool live;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.58),
        borderRadius: BorderRadius.circular(AppRadius.full),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (live) ...[
              const Icon(Icons.circle, color: Color(0xFF10B981), size: 8),
              const SizedBox(width: 5),
            ],
            Text(
              label,
              style: AppTextStyles.labelSmall.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.8,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
