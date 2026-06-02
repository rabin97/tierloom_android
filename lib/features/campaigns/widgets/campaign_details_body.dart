import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../data/campaign_models.dart';
import '../utils/campaign_colors.dart';
import '../utils/campaign_helpers.dart';
import 'brand_avatar.dart';
import 'campaign_hero_image.dart';
import 'tag_chip.dart';

class CampaignDetailsBody extends StatelessWidget {
  const CampaignDetailsBody({
    super.key,
    required this.campaign,
    required this.colors,
    required this.isPitching,
    required this.onPitch,
    required this.onRefresh,
  });

  final CampaignRecord campaign;
  final CampaignColors colors;
  final bool isPitching;
  final VoidCallback onPitch;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    final deliverables = campaign.deliverables;
    final totalDeliverables = deliverables.total;

    return RefreshIndicator(
      color: colors.accent,
      onRefresh: onRefresh,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(14, 0, 14, 24),
        children: [
          _DetailsShell(
            colors: colors,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CampaignHeroImage(
                  campaign: campaign,
                  colors: colors,
                  height: 210,
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          _StatusPill(campaign: campaign, colors: colors),
                          const SizedBox(width: 8),
                          TagChip(
                            label: campaign.typeLabel,
                            colors: colors,
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        campaign.title,
                        style: AppTextStyles.headlineSmall.copyWith(
                          color: colors.textPrimary,
                          letterSpacing: 0,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          BrandAvatar(
                            campaign: campaign,
                            colors: colors,
                            size: 38,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Campaign Creator',
                                  style: AppTextStyles.labelSmall.copyWith(
                                    color: colors.textMuted,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 1.2,
                                  ),
                                ),
                                Text(
                                  campaign.brand,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTextStyles.titleSmall.copyWith(
                                    color: colors.textPrimary,
                                    letterSpacing: 0,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _DetailsShell(
            colors: colors,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _DeadlinePanel(
                    campaign: campaign,
                    colors: colors,
                    isPitching: isPitching,
                    onPitch: onPitch,
                  ),
                  const SizedBox(height: 16),
                  _ProgressPanel(campaign: campaign, colors: colors),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          _DetailsSection(
            title: 'About this campaign',
            colors: colors,
            children: [
              Text(
                campaign.description.isEmpty
                    ? 'Campaign brief details will be added soon.'
                    : campaign.description,
                style: AppTextStyles.bodyMedium.copyWith(
                  color: colors.textSecondary,
                  letterSpacing: 0,
                  height: 1.55,
                ),
              ),
              const SizedBox(height: 14),
              _SpecGrid(
                colors: colors,
                specs: [
                  ('Campaign type', campaign.typeLabel),
                  (
                    'Content type',
                    campaign.requiredContentTypes.isEmpty
                        ? 'Flexible'
                        : campaign.requiredContentTypes
                              .map(titleCaseValue)
                              .join(', '),
                  ),
                  (
                    'Categories',
                    campaign.requiredNiches.isEmpty
                        ? 'Uncategorized'
                        : campaign.requiredNiches
                              .map(titleCaseValue)
                              .join(', '),
                  ),
                  (
                    'Exclusivity',
                    campaign.usageRights ?? 'Standard creator license',
                  ),
                ],
              ),
            ],
          ),
          if (campaign.product != null) ...[
            const SizedBox(height: 12),
            _ProductSection(campaign: campaign, colors: colors),
          ],
          const SizedBox(height: 12),
          _DetailsSection(
            title: 'Deliverables',
            colors: colors,
            children: [
              Row(
                children: [
                  _DeliverableTile(
                    label: 'Reels',
                    value: deliverables.reels,
                    colors: colors,
                  ),
                  const SizedBox(width: 8),
                  _DeliverableTile(
                    label: 'Posts',
                    value: deliverables.posts,
                    colors: colors,
                  ),
                  const SizedBox(width: 8),
                  _DeliverableTile(
                    label: 'Stories',
                    value: deliverables.stories,
                    colors: colors,
                  ),
                  const SizedBox(width: 8),
                  _DeliverableTile(
                    label: 'Videos',
                    value: deliverables.videos,
                    colors: colors,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                totalDeliverables == 0
                    ? 'Deliverable counts are flexible for this brief.'
                    : '$totalDeliverables deliverable${totalDeliverables == 1 ? '' : 's'} requested.',
                style: AppTextStyles.bodyMedium.copyWith(
                  color: colors.textSecondary,
                  letterSpacing: 0,
                ),
              ),
              const SizedBox(height: 14),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _GuidanceBlock(
                      title: 'Do\'s',
                      items: campaign.dos.isEmpty
                          ? const ['Share the content preview before upload.']
                          : campaign.dos,
                      positive: true,
                      colors: colors,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _GuidanceBlock(
                      title: 'Don\'ts',
                      items: campaign.donts.isEmpty
                          ? const ['Avoid featuring competing brands.']
                          : campaign.donts,
                      positive: false,
                      colors: colors,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          _DetailsSection(
            title: 'Eligibility & requirements',
            colors: colors,
            children: [
              _SpecGrid(
                colors: colors,
                specs: [
                  (
                    'Tier requirement',
                    campaign.tierRequirement == 'ANY'
                        ? 'Any tier'
                        : titleCaseValue(campaign.tierRequirement),
                  ),
                  (
                    'Followers',
                    campaign.minFollowers != null ||
                            campaign.maxFollowers != null
                        ? '${campaign.minFollowers ?? 0}-${campaign.maxFollowers ?? '∞'}'
                        : 'No minimum',
                  ),
                  (
                    'Min engagement',
                    campaign.minEngagementRate == null
                        ? 'Not specified'
                        : '${campaign.minEngagementRate}%',
                  ),
                  (
                    'Platforms',
                    campaign.targetPlatforms.isEmpty
                        ? 'Creator\'s choice'
                        : campaign.targetPlatforms
                              .map(titleCaseValue)
                              .join(', '),
                  ),
                  (
                    'Languages',
                    campaign.requiredLanguages.isEmpty
                        ? 'Any'
                        : campaign.requiredLanguages.join(', '),
                  ),
                  (
                    'Countries',
                    campaign.targetCountries.isEmpty
                        ? 'Global'
                        : campaign.targetCountries.join(', '),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          _DetailsSection(
            title: 'Timeline',
            colors: colors,
            children: [
              _SpecGrid(
                colors: colors,
                specs: [
                  (
                    'Application deadline',
                    formatDateTime(campaign.applicationDeadline),
                  ),
                  (
                    'Campaign starts',
                    formatDate(campaign.campaignStartDate, 'After acceptance'),
                  ),
                  (
                    'Campaign ends',
                    formatDate(campaign.campaignEndDate, 'TBD'),
                  ),
                  (
                    'Content delivery',
                    formatDate(campaign.contentDeadline, 'TBD'),
                  ),
                  ('Posted on', formatDate(campaign.createdAt, '-')),
                  ('Last updated', formatDate(campaign.updatedAt, '-')),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          _DetailsSection(
            title: 'Compensation & usage rights',
            colors: colors,
            children: [
              _SpecGrid(
                colors: colors,
                specs: [
                  ('Currency', campaign.currency),
                  ('Budget', campaign.budgetLabel),
                  (
                    'Usage rights',
                    campaign.usageRights ?? 'Standard creator license',
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Private sub-widgets (implementation details of CampaignDetailsBody)
// ─────────────────────────────────────────────────────────────────────────────

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.campaign, required this.colors});

  final CampaignRecord campaign;
  final CampaignColors colors;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: campaign.status == 'OPEN' ? colors.successSoft : colors.footer,
        borderRadius: BorderRadius.circular(AppRadius.full),
        border: Border.all(
          color: campaign.status == 'OPEN'
              ? colors.successBorder
              : colors.border,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        child: Text(
          campaign.status,
          style: AppTextStyles.labelSmall.copyWith(
            color: campaign.status == 'OPEN'
                ? colors.successText
                : colors.textSecondary,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.6,
          ),
        ),
      ),
    );
  }
}

class _DeadlinePanel extends StatelessWidget {
  const _DeadlinePanel({
    required this.campaign,
    required this.colors,
    required this.isPitching,
    required this.onPitch,
  });

  final CampaignRecord campaign;
  final CampaignColors colors;
  final bool isPitching;
  final VoidCallback onPitch;

  @override
  Widget build(BuildContext context) {
    final days = campaign.daysRemaining ?? 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              '$days',
              style: AppTextStyles.displaySmall.copyWith(
                color: colors.warningText,
                fontWeight: FontWeight.w800,
                letterSpacing: 0,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'days remaining',
                    style: AppTextStyles.titleSmall.copyWith(
                      color: colors.textPrimary,
                      letterSpacing: 0,
                    ),
                  ),
                  Text(
                    'Pitch by ${formatDate(campaign.applicationDeadline, 'No deadline')}',
                    style: AppTextStyles.bodySmall.copyWith(
                      color: colors.textMuted,
                      letterSpacing: 0,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        _InlineStat(
          label: 'Compensation',
          value: campaign.budgetLabel,
          colors: colors,
        ),
        _InlineStat(
          label: 'Deliverables',
          value: campaign.deliverables.total == 0
              ? 'Flexible'
              : '${campaign.deliverables.total} items',
          colors: colors,
        ),
        _InlineStat(
          label: 'Spots',
          value: '${campaign.acceptedCount} / ${campaign.maxCreators}',
          colors: colors,
        ),
        const SizedBox(height: 14),
        FilledButton.icon(
          onPressed: campaign.hasApplied || isPitching ? null : onPitch,
          icon: Icon(
            campaign.hasApplied
                ? Icons.check_circle_rounded
                : Icons.send_rounded,
          ),
          label: Text(
            campaign.hasApplied
                ? 'Pitch Sent'
                : isPitching
                ? 'Submitting pitch...'
                : 'Pitch a Collaboration',
          ),
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
        ),
        if (campaign.hasApplied) ...[
          const SizedBox(height: 10),
          Text(
            'The brand has been notified and can review your creator profile and portfolio.',
            style: AppTextStyles.bodySmall.copyWith(
              color: AppColors.successLight,
              letterSpacing: 0,
            ),
          ),
        ],
      ],
    );
  }
}

class _InlineStat extends StatelessWidget {
  const _InlineStat({
    required this.label,
    required this.value,
    required this.colors,
  });

  final String label;
  final String value;
  final CampaignColors colors;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Text(
            label,
            style: AppTextStyles.bodyMedium.copyWith(
              color: colors.textMuted,
              letterSpacing: 0,
            ),
          ),
          const Spacer(),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: AppTextStyles.labelLarge.copyWith(
                color: colors.textPrimary,
                letterSpacing: 0,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProgressPanel extends StatelessWidget {
  const _ProgressPanel({required this.campaign, required this.colors});

  final CampaignRecord campaign;
  final CampaignColors colors;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.footer,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(13),
        child: Column(
          children: [
            Row(
              children: [
                Text(
                  'Interested Creators',
                  style: AppTextStyles.labelMedium.copyWith(
                    color: colors.textSecondary,
                    letterSpacing: 0,
                  ),
                ),
                const Spacer(),
                Text(
                  '${campaign.applicationCount} / ${campaign.maxCreators}',
                  style: AppTextStyles.labelLarge.copyWith(
                    color: colors.textPrimary,
                    letterSpacing: 0,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.full),
              child: LinearProgressIndicator(
                value: campaign.applicantPercent,
                minHeight: 7,
                color: colors.accent,
                backgroundColor: colors.border,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Text(
                  campaign.applicationCount == 0
                      ? 'Be the first to pitch'
                      : 'Pitches open',
                  style: AppTextStyles.bodySmall.copyWith(
                    color: colors.textMuted,
                    letterSpacing: 0,
                  ),
                ),
                const Spacer(),
                Text(
                  '${campaign.spotsOpen} spot${campaign.spotsOpen == 1 ? '' : 's'} open',
                  style: AppTextStyles.bodySmall.copyWith(
                    color: colors.textMuted,
                    letterSpacing: 0,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _DetailsShell extends StatelessWidget {
  const _DetailsShell({required this.colors, required this.child});

  final CampaignColors colors;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.card,
          border: Border.all(color: colors.border),
        ),
        child: child,
      ),
    );
  }
}

class _DetailsSection extends StatelessWidget {
  const _DetailsSection({
    required this.title,
    required this.colors,
    required this.children,
  });

  final String title;
  final CampaignColors colors;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return _DetailsShell(
      colors: colors,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: AppTextStyles.titleMedium.copyWith(
                color: colors.textPrimary,
                letterSpacing: 0,
              ),
            ),
            const SizedBox(height: 12),
            ...children,
          ],
        ),
      ),
    );
  }
}

class _SpecGrid extends StatelessWidget {
  const _SpecGrid({required this.colors, required this.specs});

  final CampaignColors colors;
  final List<(String, String)> specs;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.border,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: specs.map((spec) {
            return DecoratedBox(
              decoration: BoxDecoration(color: colors.card),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 13,
                  vertical: 11,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        spec.$1,
                        style: AppTextStyles.labelSmall.copyWith(
                          color: colors.textMuted,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        spec.$2,
                        textAlign: TextAlign.end,
                        style: AppTextStyles.labelLarge.copyWith(
                          color: colors.textPrimary,
                          letterSpacing: 0,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }
}

class _DeliverableTile extends StatelessWidget {
  const _DeliverableTile({
    required this.label,
    required this.value,
    required this.colors,
  });

  final String label;
  final int value;
  final CampaignColors colors;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.footer,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: colors.border),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Column(
            children: [
              Text(
                '$value',
                style: AppTextStyles.titleLarge.copyWith(
                  color: colors.textPrimary,
                  letterSpacing: 0,
                ),
              ),
              Text(
                label,
                style: AppTextStyles.labelSmall.copyWith(
                  color: colors.textMuted,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GuidanceBlock extends StatelessWidget {
  const _GuidanceBlock({
    required this.title,
    required this.items,
    required this.positive,
    required this.colors,
  });

  final String title;
  final List<String> items;
  final bool positive;
  final CampaignColors colors;

  @override
  Widget build(BuildContext context) {
    final foreground = positive ? colors.successText : colors.errorText;
    final background = positive ? colors.successSoft : colors.errorSoft;
    final border = positive ? colors.successBorder : colors.errorBorder;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: AppTextStyles.labelLarge.copyWith(
                color: foreground,
                letterSpacing: 0,
              ),
            ),
            const SizedBox(height: 8),
            ...items
                .take(4)
                .map(
                  (item) => Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          positive
                              ? Icons.check_rounded
                              : Icons.close_rounded,
                          color: foreground,
                          size: 16,
                        ),
                        const SizedBox(width: 5),
                        Expanded(
                          child: Text(
                            item,
                            style: AppTextStyles.bodySmall.copyWith(
                              color: colors.textSecondary,
                              letterSpacing: 0,
                            ),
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

class _ProductSection extends StatelessWidget {
  const _ProductSection({required this.campaign, required this.colors});

  final CampaignRecord campaign;
  final CampaignColors colors;

  @override
  Widget build(BuildContext context) {
    final product = campaign.product!;

    return _DetailsSection(
      title: 'Product Provided',
      colors: colors,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 86,
              height: 86,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: colors.footer,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: colors.border),
              ),
              child: product.imageUrl == null
                  ? Icon(
                      Icons.inventory_2_outlined,
                      color: colors.textMuted,
                    )
                  : Image.network(product.imageUrl!, fit: BoxFit.cover),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.name,
                    style: AppTextStyles.titleSmall.copyWith(
                      color: colors.textPrimary,
                      letterSpacing: 0,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    product.description,
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: colors.textSecondary,
                      letterSpacing: 0,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}
