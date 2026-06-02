import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../data/campaign_models.dart';
import '../utils/campaign_colors.dart';

class CampaignFeedHeader extends StatelessWidget {
  const CampaignFeedHeader({
    super.key,
    required this.colors,
    required this.mode,
    required this.total,
    required this.onModeChange,
  });

  final CampaignColors colors;
  final CampaignMode mode;
  final int total;
  final ValueChanged<CampaignMode> onModeChange;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Campaign feed',
                      style: AppTextStyles.labelSmall.copyWith(
                        color: colors.textMuted,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.8,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      mode.label,
                      style: AppTextStyles.titleLarge.copyWith(
                        color: colors.textPrimary,
                        letterSpacing: 0,
                      ),
                    ),
                  ],
                ),
              ),
              DecoratedBox(
                decoration: BoxDecoration(
                  color: colors.accentSoft,
                  borderRadius: BorderRadius.circular(AppRadius.full),
                  border: Border.all(color: colors.accentBorder),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 7,
                  ),
                  child: Text(
                    '$total live',
                    style: AppTextStyles.labelSmall.copyWith(
                      color: colors.accentText,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 11),
          Text(
            mode.description,
            style: AppTextStyles.bodyMedium.copyWith(
              color: colors.textSecondary,
              letterSpacing: 0,
            ),
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: CampaignMode.values.map((candidate) {
                final selected = candidate == mode;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    selected: selected,
                    label: Text(candidate.label),
                    onSelected: (_) => onModeChange(candidate),
                    selectedColor: colors.accentSoft,
                    backgroundColor: colors.card,
                    side: BorderSide(
                      color: selected ? colors.accentBorder : colors.border,
                    ),
                    labelStyle: AppTextStyles.labelMedium.copyWith(
                      color: selected
                          ? colors.accentText
                          : colors.textSecondary,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0,
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}
