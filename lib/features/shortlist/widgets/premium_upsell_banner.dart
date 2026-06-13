import 'dart:ui';
import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../data/shortlist_models.dart';
import 'creator_card.dart';

class PremiumUpsellBanner extends StatelessWidget {
  const PremiumUpsellBanner({
    super.key,
    required this.onUpgradePressed,
  });

  final VoidCallback onUpgradePressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: isDark ? AppColors.warningDark.withValues(alpha: 0.15) : AppColors.warningLight.withValues(alpha: 0.7),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 30,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          _buildTextContent(context, isDark),
          _buildLockedPreview(isDark),
        ],
      ),
    );
  }

  Widget _buildTextContent(BuildContext context, bool isDark) {
    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: isDark ? AppColors.warningDark.withValues(alpha: 0.1) : AppColors.warningContainerLight,
              border: Border.all(
                color: isDark ? AppColors.warningDark.withValues(alpha: 0.2) : AppColors.warningLight.withValues(alpha: 0.4),
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.auto_awesome_rounded, size: 14, color: isDark ? AppColors.warningDark : AppColors.warningLight),
                const SizedBox(width: 8),
                Text(
                  'PREMIUM MATCH INTELLIGENCE',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.2,
                    color: isDark ? AppColors.warningDark : AppColors.warningLight,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Unlock AI-ranked creators for this campaign.',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w700,
              color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Tierloom scans eligible creators across the platform, scores campaign fit, and turns the strongest matches into an offer-ready shortlist.',
            style: TextStyle(
              fontSize: 14,
              color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 24),
          _buildFeatureGrid(isDark),
          const SizedBox(height: 28),
          Row(
            children: [
              ElevatedButton(
                onPressed: onUpgradePressed,
                style: ElevatedButton.styleFrom(
                  backgroundColor: isDark ? AppColors.white : AppColors.black,
                  foregroundColor: isDark ? AppColors.black : AppColors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                ),
                child: const Text('Upgrade to Premium', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Row(
                  children: [
                    Icon(Icons.lock_outline_rounded, size: 16, color: isDark ? AppColors.textTertiaryDark : AppColors.textTertiaryLight),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Match reasons stay locked until Premium is active.',
                        style: TextStyle(
                          fontSize: 12,
                          color: isDark ? AppColors.textTertiaryDark : AppColors.textTertiaryLight,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFeatureGrid(bool isDark) {
    return Column(
      children: [
        _buildFeatureItem(
          isDark,
          'PLATFORM SCAN',
          'Whole network',
          'Rank creators across Tierloom, not just saved profiles.',
        ),
        const SizedBox(height: 8),
        _buildFeatureItem(
          isDark,
          'FIT SCORING',
          'AI-ranked',
          'Audience, niche, budget, format, and response signals.',
        ),
        const SizedBox(height: 8),
        _buildFeatureItem(
          isDark,
          'OUTREACH PATH',
          'Offer-ready',
          'Move best matches into message, negotiate, and offer flows.',
        ),
      ],
    );
  }

  Widget _buildFeatureItem(bool isDark, String label, String value, String detail) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceElevatedDark : AppColors.surfaceElevatedLight,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? AppColors.borderDark : AppColors.borderLight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.2,
              color: isDark ? AppColors.textTertiaryDark : AppColors.textTertiaryLight,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            detail,
            style: TextStyle(
              fontSize: 12,
              color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLockedPreview(bool isDark) {
    final previewCreators = dummyCreatorShortlist.take(3).toList();

    return Container(
      color: isDark ? AppColors.secondaryContainerDark.withValues(alpha: 0.3) : AppColors.secondaryContainerLight.withValues(alpha: 0.3),
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'LOCKED PREVIEW',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.2,
                      color: isDark ? AppColors.textTertiaryDark : AppColors.textTertiaryLight,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Top campaign matches',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.white : AppColors.black,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.lock_rounded,
                  size: 16,
                  color: isDark ? AppColors.black : AppColors.white,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Stack(
            children: [
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: previewCreators.length,
                separatorBuilder: (context, index) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  return CreatorCard(
                    creator: previewCreators[index],
                    isLockedPreview: true,
                  );
                },
              ),
              Positioned.fill(
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.transparent,
                        isDark ? AppColors.backgroundDark.withValues(alpha: 0.9) : AppColors.backgroundLight.withValues(alpha: 0.9),
                      ],
                      stops: const [0.4, 1.0],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
