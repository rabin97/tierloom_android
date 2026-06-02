import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../data/campaign_models.dart';
import '../utils/campaign_colors.dart';
import '../utils/campaign_helpers.dart';
import 'brand_avatar.dart';
import 'campaign_hero_image.dart';
import 'tag_chip.dart';

class CampaignCard extends StatelessWidget {
  const CampaignCard({
    super.key,
    required this.campaign,
    required this.colors,
    required this.isPitching,
    required this.onDetails,
    required this.onPitch,
  });

  final CampaignRecord campaign;
  final CampaignColors colors;
  final bool isPitching;
  final VoidCallback onDetails;
  final VoidCallback onPitch;

  @override
  Widget build(BuildContext context) {
    final countries = campaign.targetCountries.isEmpty
        ? ['Global']
        : campaign.targetCountries;
    final niches = campaign.requiredNiches.take(2).toList();

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.border),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CampaignHeroImage(campaign: campaign, colors: colors, height: 86),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  BrandAvatar(campaign: campaign, colors: colors, size: 42),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          campaign.brand,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.labelLarge.copyWith(
                            color: colors.textSecondary,
                            letterSpacing: 0,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          campaign.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.titleMedium.copyWith(
                            color: colors.textPrimary,
                            fontSize: 17,
                            height: 1.22,
                            letterSpacing: 0,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (campaign.matchScore > 0)
                    _ScoreBadge(score: campaign.matchScore, colors: colors),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 7,
                    children: [
                      _MiniMeta(
                        icon: Icons.public_rounded,
                        text: countries.first,
                        colors: colors,
                      ),
                      _MiniMeta(
                        icon: Icons.groups_rounded,
                        text:
                            '${campaign.maxCreators} creator${campaign.maxCreators == 1 ? '' : 's'}',
                        colors: colors,
                      ),
                      _MiniMeta(
                        icon: Icons.workspace_premium_outlined,
                        text: campaign.tierRequirement == 'ANY'
                            ? 'Any tier'
                            : titleCaseValue(campaign.tierRequirement),
                        colors: colors,
                      ),
                    ],
                  ),
                  if (niches.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 7,
                      runSpacing: 7,
                      children: niches
                          .map(
                            (niche) => TagChip(
                              label: titleCaseValue(niche),
                              colors: colors,
                            ),
                          )
                          .toList(),
                    ),
                  ],
                ],
              ),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                color: colors.footer,
                border: Border(top: BorderSide(color: colors.border)),
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                child: Row(
                  children: [
                    _DaysMeter(campaign: campaign, colors: colors),
                    const Spacer(),
                    TextButton(
                      onPressed: onDetails,
                      style: TextButton.styleFrom(
                        foregroundColor: colors.textPrimary,
                        textStyle: AppTextStyles.labelLarge.copyWith(
                          letterSpacing: 0,
                        ),
                      ),
                      child: const Text('View details'),
                    ),
                    FilledButton.icon(
                      onPressed: campaign.hasApplied || isPitching
                          ? null
                          : onPitch,
                      icon: Icon(
                        campaign.hasApplied
                            ? Icons.check_circle_rounded
                            : Icons.send_rounded,
                        size: 17,
                      ),
                      label: Text(
                        campaign.hasApplied
                            ? 'Pitch sent'
                            : isPitching
                            ? 'Sending'
                            : 'Pitch',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Private sub-widgets (implementation details of CampaignCard)
// ─────────────────────────────────────────────────────────────────────────────

class _ScoreBadge extends StatelessWidget {
  const _ScoreBadge({required this.score, required this.colors});

  final int score;
  final CampaignColors colors;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.warningSoft,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: colors.warningBorder),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        child: Text(
          '$score%',
          style: AppTextStyles.labelSmall.copyWith(
            color: colors.warningText,
            fontWeight: FontWeight.w900,
            letterSpacing: 0,
          ),
        ),
      ),
    );
  }
}

class _MiniMeta extends StatelessWidget {
  const _MiniMeta({
    required this.icon,
    required this.text,
    required this.colors,
  });

  final IconData icon;
  final String text;
  final CampaignColors colors;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: colors.textMuted, size: 14),
        const SizedBox(width: 4),
        Text(
          text,
          style: AppTextStyles.bodySmall.copyWith(
            color: colors.textMuted,
            letterSpacing: 0,
          ),
        ),
      ],
    );
  }
}

class _DaysMeter extends StatelessWidget {
  const _DaysMeter({required this.campaign, required this.colors});

  final CampaignRecord campaign;
  final CampaignColors colors;

  @override
  Widget build(BuildContext context) {
    final days = campaign.daysRemaining;
    return Row(
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            color: colors.warningSoft,
            shape: BoxShape.circle,
            border: Border.all(color: colors.warningBorder),
          ),
          child: SizedBox(
            width: 36,
            height: 36,
            child: Center(
              child: Text(
                days == null ? '--' : '${days.clamp(0, 99)}d',
                style: AppTextStyles.labelSmall.copyWith(
                  color: colors.warningText,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              days == null ? campaign.applicationWindow : '$days days left',
              style: AppTextStyles.labelMedium.copyWith(
                color: colors.textPrimary,
                fontWeight: FontWeight.w800,
                letterSpacing: 0,
              ),
            ),
            Text(
              formatDate(campaign.applicationDeadline, 'No deadline'),
              style: AppTextStyles.bodySmall.copyWith(
                color: colors.textMuted,
                letterSpacing: 0,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
